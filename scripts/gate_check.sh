#!/bin/bash
set -e
BASE_COMMIT=${BASE_COMMIT:-"${BASE_SHA:-origin/main}"}
LOG_FILE="gate_log.txt"
> "$LOG_FILE"
log() {
    echo "$1" | tee -a "$LOG_FILE"
}
log "=== 0. 环境初始化 ==="
log "Base Commit: $BASE_COMMIT"

# 1. 解析契约与统一变更集（含未跟踪文件，先查 forbidden/dependency 再查 allowed）
log "\n=== 1. 范围检查与依赖检查 ==="
ALL_CHANGED_FILES=$( { git diff --name-only "$BASE_COMMIT" HEAD; git ls-files --others --exclude-standard; } | grep -v '^$' | grep -v '^scripts/verify_manifest.py$' | sort -u )
SCOPE_RESULT=$(ALL_CHANGED_FILES="$ALL_CHANGED_FILES" python - <<'PY'
import fnmatch
import os
import sys

import yaml

with open("contract.yaml", "r", encoding="utf-8") as f:
    contract = yaml.safe_load(f) or {}
allowed = contract.get("allowed_files") or []
deps = contract.get("dependency_files") or []
forbidden = contract.get("forbidden_files") or []
min_coverage = (contract.get("test_requirements") or {}).get("min_coverage", 80)

changed = [p for p in os.environ.get("ALL_CHANGED_FILES", "").splitlines() if p.strip()]
violations = []
for path in changed:
    if any(fnmatch.fnmatch(path, pattern) for pattern in forbidden + deps):
        violations.append(f" 错误：修改了禁止/依赖文件: {path}")
    elif not any(fnmatch.fnmatch(path, pattern) for pattern in allowed):
        violations.append(f" 错误：修改了未授权文件: {path}")

if violations:
    for line in violations:
        print(line, file=sys.stderr)
    sys.exit(1)

print(" 范围与依赖检查通过")
print(" ".join(allowed), "|", " ".join(deps), "|", min_coverage)
PY
)
log "$SCOPE_RESULT"
MIN_COVERAGE=$(echo "$SCOPE_RESULT" | tail -n 1 | awk -F'|' '{print $3}' | tr -d ' ')

# 2. 编译检查
log "\n=== 2. 编译检查 ==="
python -m compileall -q src tests
log " 编译检查通过"

# 3. 仅对变更的 Python 文件做 lint
log "\n=== 3. Lint 检查 ==="
CHANGED_PY=$(echo "$ALL_CHANGED_FILES" | grep -E '\.py$' || true)
if [ -n "$CHANGED_PY" ]; then
    echo "$CHANGED_PY" | xargs flake8
fi
log " Lint 检查通过"

# 4. 测试弱化检查（遍历所有变更测试文件 diff）
log "\n=== 4. 测试弱化检查 ==="
TEST_DIFF=$(git diff "$BASE_COMMIT" HEAD -- 'tests/*.py')
TEST_DIFF="$TEST_DIFF" python - <<'PY'
import os
import re
import sys

diff = os.environ.get("TEST_DIFF", "")
weak_assert = re.search(r'^\+.*assert\s+len\([^)]+\)\s*>=\s*0', diff, re.MULTILINE)
empty_test = re.search(r'^\+.*def\s+test_\w+\s*\(\s*\)\s*:\s*pass', diff, re.MULTILINE)
if weak_assert:
    print(" 错误：检测到新增的弱断言 (assert len(...) >= 0)！")
    print(f"内容: {weak_assert.group(0)}")
    sys.exit(1)
if empty_test:
    print(" 错误：检测到新增的空测试 (def test_...(): pass)！")
    print(f"内容: {empty_test.group(0)}")
    sys.exit(1)
PY
log " 测试弱化检查通过"

# 5. 运行测试与增量覆盖率
log "\n=== 5. 运行测试与覆盖率 ==="
pytest --cov=src --cov-report=xml
diff-cover coverage.xml --compare-branch="$BASE_COMMIT" --fail-under="$MIN_COVERAGE"
log " 测试与增量覆盖率通过"
exit 0
