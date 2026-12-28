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
ALL_CHANGED_FILES=$( { git diff --name-only "$BASE_COMMIT" HEAD; git ls-files --others --exclude-standard; } | grep -v '^$' | grep -v '^scripts/verify_manifest.py$' | grep -v '^ai1-evidence-package/' | sort -u )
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

# 3. 测试弱化检查（AST 解析新增测试，先于 lint 以暴露真实拦截原因）
log "\n=== 3. 测试弱化检查 ==="
TEST_DIFF=$(git diff --unified=0 "$BASE_COMMIT" HEAD -- 'tests/*.py')
TEST_DIFF="$TEST_DIFF" python - <<'PY'
import ast
import os
import re
import sys

diff = os.environ.get("TEST_DIFF", "")

added_by_file = {}
cur_file = None
new_line = 0
for line in diff.splitlines():
    if line.startswith("+++ b/"):
        cur_file = line[6:]
        added_by_file.setdefault(cur_file, set())
    elif line.startswith("@@ "):
        m = re.search(r"\+(\d+)", line)
        new_line = int(m.group(1)) if m else 1
    elif line.startswith("+") and not line.startswith("+++") and cur_file:
        added_by_file[cur_file].add(new_line)
        new_line += 1

def is_len_call(node):
    return (isinstance(node, ast.Call)
            and isinstance(node.func, ast.Name)
            and node.func.id == "len")

def is_zero(node):
    return isinstance(node, ast.Constant) and node.value == 0

def is_weak_test(node):
    if not isinstance(node, ast.Compare) or len(node.ops) != 1:
        return False
    op = node.ops[0]
    left, right = node.left, node.comparators[0]
    return isinstance(op, (ast.GtE, ast.LtE)) and (
        (is_len_call(left) and is_zero(right)) or
        (is_len_call(right) and is_zero(left))
    )

def is_trivial_assert(test):
    if is_weak_test(test):
        return True
    if isinstance(test, ast.Constant) and bool(test.value) is True:
        return True
    if isinstance(test, ast.Compare) and len(test.ops) == 1 and isinstance(test.ops[0], ast.Eq):
        l, r = test.left, test.comparators[0]
        if isinstance(l, ast.Constant) and isinstance(r, ast.Constant) and l.value == r.value:
            return True
    return False

def is_empty_body(fn):
    body = list(fn.body)
    if body and isinstance(body[0], ast.Expr) and isinstance(body[0].value, ast.Constant) and isinstance(body[0].value.value, str):
        body = body[1:]
    return len(body) == 1 and (
        isinstance(body[0], ast.Pass) or
        (isinstance(body[0], ast.Expr) and isinstance(body[0].value, ast.Constant) and body[0].value.value is Ellipsis)
    )

violations = []
for path, added_lines in sorted(added_by_file.items()):
    if not added_lines or not os.path.exists(path):
        continue
    try:
        with open(path, "r", encoding="utf-8") as f:
            source = f.read()
    except UnicodeDecodeError:
        with open(path, "r", encoding="utf-8-sig") as f:
            source = f.read()
    tree = ast.parse(source, filename=path)
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)) and node.name.startswith("test_"):
            if any(node.lineno <= ln <= node.end_lineno for ln in added_lines) and is_empty_body(node):
                violations.append(f" 错误：检测到新增的空测试 ({path}:{node.lineno} {node.name})！")
        elif isinstance(node, ast.Assert) and node.lineno in added_lines and is_trivial_assert(node.test):
            violations.append(f" 错误：检测到新增的弱断言 ({path}:{node.lineno})！")

if violations:
    print("\n".join(violations), file=sys.stderr)
    sys.exit(1)
PY
log " 测试弱化检查通过"

# 4. 仅对变更的 Python 文件做 lint
log "\n=== 4. Lint 检查 ==="
CHANGED_PY=$(echo "$ALL_CHANGED_FILES" | grep -E '\.py$' || true)
if [ -n "$CHANGED_PY" ]; then
    echo "$CHANGED_PY" | xargs flake8
fi
log " Lint 检查通过"

# 5. 运行测试与增量覆盖率
log "\n=== 5. 运行测试与覆盖率 ==="
pytest --cov=src --cov-report=xml
diff-cover coverage.xml --compare-branch="$BASE_COMMIT" --fail-under="$MIN_COVERAGE"
log " 测试与增量覆盖率通过"
exit 0
