#!/usr/bin/env python3
"""AI1 任务契约机器校验器：对照治理契约 contract.yaml 检查单次任务契约。"""

from __future__ import annotations

import argparse
import fnmatch
import re
import subprocess
import sys
from pathlib import Path

import yaml

CORE_TRUST_PATTERNS = [
    ".github/workflows/*",
    "manifest.json",
    "scripts/*",
    "contract.yaml",
    "requirements.txt",
]
REQUIRED_FIELDS = [
    "task_id", "base_commit", "risk_level", "max_retries", "max_total_retries",
    "goal", "acceptance_criteria", "allowed_files", "forbidden_files",
    "test_command", "rollback_plan", "owner_approval",
]
SHA40 = re.compile(r"^[0-9a-f]{40}$")
TASK_ID = re.compile(r"^[a-z0-9][a-z0-9-]*$")
SAFE_TEST_CMD = re.compile(r"^(?:python\s+-m\s+)?pytest(?:\s+[\w./=\-]+)*$")
HUMAN_CARD_LABELS = (
    "要干什么：", "能改什么：", "不准碰什么：",
    "怎么算做完：", "干砸了怎么办：", "基于哪个版本：",
)
HUMAN_CARD_FORBIDDEN = (
    "base_commit", "task_id", "allowed_files", "forbidden_files",
    "owner_approval", "diff-cover", "pytest", "flake8", "sha",
    "yaml", "manifest", "workflow", "contract.yaml", "requirements.txt",
    "git", "commit", "src/", "tests/", "80%", "40 位", "40位", ">=",
)


def load_yaml(path: Path) -> dict:
    with path.open("r", encoding="utf-8") as f:
        data = yaml.safe_load(f)
    if not isinstance(data, dict):
        raise ValueError(f"{path} 不是 YAML 映射")
    return data


def validate(
    contract_path: Path, governance_path: Path, base_commit: str | None
) -> list[str]:
    errors: list[str] = []
    gov = load_yaml(governance_path)
    task = load_yaml(contract_path)

    card = task.get("human_card")
    if not isinstance(card, list) or len(card) != len(HUMAN_CARD_LABELS):
        errors.append(f"human_card 须为 {len(HUMAN_CARD_LABELS)} 行字符串列表（人话审批卡）")
    else:
        for idx, (line, label) in enumerate(zip(card, HUMAN_CARD_LABELS), 1):
            if not isinstance(line, str) or not line.startswith(label):
                errors.append(f"human_card 第 {idx} 行须以「{label}」开头且内容非空")
                continue
            if not line[len(label):].strip():
                errors.append(f"human_card 第 {idx} 行须以「{label}」开头且内容非空")
            if isinstance(line, str):
                low = line.lower()
                for bad in HUMAN_CARD_FORBIDDEN:
                    if bad in low:
                        errors.append(
                            f"human_card 第 {idx} 行含禁用术语「{bad}」：{line}"
                        )
                if len(line) > 80:
                    errors.append(f"human_card 第 {idx} 行超过 80 字，不够人话")

    for field in REQUIRED_FIELDS:
        if field not in task:
            errors.append(f"缺少必填字段: {field}")
    if errors:
        return errors

    task_id = task["task_id"]
    if not isinstance(task_id, str) or not TASK_ID.match(task_id):
        errors.append("task_id 须为小写字母数字与连字符组成的非空串")
    base_sha = task["base_commit"]
    if not isinstance(base_sha, str) or not SHA40.match(base_sha):
        errors.append("base_commit 须为 40 位小写十六进制 SHA")
    elif base_commit and task["base_commit"] != base_commit:
        errors.append(
            f"base_commit 与 main 不一致: {base_sha} != {base_commit}"
        )
    if task["risk_level"] not in ("low", "medium", "high"):
        errors.append("risk_level 须为 low|medium|high")
    for field, upper in (("max_retries", 3), ("max_total_retries", 5)):
        val = task[field]
        if (not isinstance(val, int) or isinstance(val, bool)
                or not 1 <= val <= upper):
            errors.append(f"{field} 须为 1..{upper} 的整数")
    mr = task["max_retries"]
    mtr = task["max_total_retries"]
    if isinstance(mr, int) and isinstance(mtr, int) and mtr < mr:
        errors.append("max_total_retries 不得小于 max_retries")
    if not isinstance(task["goal"], str) or not task["goal"].strip():
        errors.append("goal 不得为空")
    criteria = task["acceptance_criteria"]
    if not isinstance(criteria, list) or not criteria:
        errors.append("acceptance_criteria 须为非空列表")
    rollback = task["rollback_plan"]
    if not isinstance(rollback, str) or not rollback.strip():
        errors.append("rollback_plan 不得为空")
    if task["owner_approval"] is not True:
        errors.append("owner_approval 必须为 true（人已明确批准）")
    test_cmd = task["test_command"]
    if (not isinstance(test_cmd, str)
            or not SAFE_TEST_CMD.match(test_cmd.strip())):
        errors.append("test_command 只允许 pytest / python -m pytest 形式")

    gov_allowed = gov.get("allowed_files") or []
    allowed = task["allowed_files"]
    forbidden = task["forbidden_files"]
    if not isinstance(allowed, list) or not allowed:
        errors.append("allowed_files 须为非空列表")
        return errors
    if not isinstance(forbidden, list):
        errors.append("forbidden_files 须为列表")
        return errors

    for pattern in CORE_TRUST_PATTERNS:
        if not any(fnmatch.fnmatch(pattern, f) for f in forbidden):
            errors.append(f"forbidden_files 必须包含核心信任文件模式: {pattern}")
    for pattern in allowed:
        if not isinstance(pattern, str):
            errors.append("allowed_files 项须为字符串")
            continue
        if any(fnmatch.fnmatch(pattern, core) or fnmatch.fnmatch(core, pattern)
               for core in CORE_TRUST_PATTERNS):
            errors.append(f"allowed_files 触碰核心信任/依赖文件: {pattern}")
        if not any(fnmatch.fnmatch(pattern, g) for g in gov_allowed):
            errors.append(f"allowed_files 超出治理契约范围: {pattern}")
        if any(fnmatch.fnmatch(pattern, f) for f in forbidden):
            errors.append(f"allowed_files 与 forbidden_files 冲突: {pattern}")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("contract", type=Path, help="AI1 任务契约 YAML")
    parser.add_argument(
        "--governance", type=Path, default=Path("contract.yaml")
    )
    parser.add_argument(
        "--base-commit", default=None, help="期望的 main SHA（默认从 git 读取）"
    )
    args = parser.parse_args()

    base = args.base_commit
    if base is None:
        # 示例契约仅作格式样例，不绑定到 main tip；真实任务契约必须对齐 main。
        if args.contract.name == "task-contract.example.yaml":
            base = None
        else:
            try:
                base = subprocess.check_output(
                    ["git", "rev-parse", "origin/main"],
                    text=True,
                    stderr=subprocess.DEVNULL,
                ).strip()
            except (subprocess.CalledProcessError, FileNotFoundError):
                base = None
    errors = validate(args.contract, args.governance, base)
    if errors:
        for e in errors:
            print(f"错误：{e}", file=sys.stderr)
        return 1
    print("AI1 任务契约校验通过")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
