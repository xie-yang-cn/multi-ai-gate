#!/bin/bash
set -e
BASE_COMMIT=${BASE_COMMIT:-"origin/main"}
LOG_FILE="gate_log.txt"
> "$LOG_FILE"
log() {
    echo -e "$1" | tee -a "$LOG_FILE"
}
log "=== 0. 环境初始化 ==="
log "Base Commit: $BASE_COMMIT"
# 1. 范围检查与依赖检查
log "\n=== 1. 范围检查与依赖检查 ==="
CHANGED_FILES=$(git diff --name-only $BASE_COMMIT HEAD)
UNTRACKED_FILES=$(git ls-files --others --exclude-standard)
if [ -n "$UNTRACKED_FILES" ]; then
    log " 错误：发现未跟踪的违规文件！"
    log "违规文件: $UNTRACKED_FILES"
    exit 1
fi
for file in $CHANGED_FILES; do
    if [[ " ${dependency_files[@]} " =~ " ${file} " ]]; then
        log " 错误：检测到依赖文件变更！"
        log "违规文件: $file"
        exit 1
    fi
    
    if [[ ! " ${allowed_files[@]} " =~ " ${file} " ]]; then
        log " 错误：修改了未授权文件！"
        log "违规文件: $file"
        exit 1
    fi
done
log " 范围与依赖检查通过"
# 2. 测试弱化检查 (Python 正则多行匹配)
log "\n=== 2. 测试弱化检查 ==="
TEST_DIFF=$(git diff $BASE_COMMIT HEAD -- 'tests/*.py')
python3 - <<EOF
import re
import sys
diff = """$TEST_DIFF"""
# 匹配新增行中的弱断言或空测试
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
EOF
if [ $? -ne 0 ]; then
    exit 1
fi
log " 测试弱化检查通过"
# 3. 运行测试与覆盖率
log "\n=== 3. 运行测试与覆盖率 ==="
pytest --cov=src --cov-report=xml
log " 测试通过"
exit 0
