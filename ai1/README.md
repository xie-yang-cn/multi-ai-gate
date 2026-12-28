# AI1（主控 Agent）协议

> 本目录是**核心信任文件**，已纳入 `manifest.json` 锁定，并由 workflow `CHANGED_CORE` 与 `contract.yaml` `forbidden_files` 保护：PR 禁止修改，任何协议变更须走 bootstrap（临时移除 main 保护 → 同步更新清单与保护列表 → 推入 main → 重建保护）。
> 运行证据（如 `evidence-pr*`、任务契约实例）仍放 `.memsearch/ai1/`，由 `.gitignore` 忽略，不进入 Git 变更集。

## 角色边界（三条铁律）

1. **人决策不翻译**：AI1 只把人的模糊需求收敛为机器可读契约，不替人拍板；`owner_approval` 必须为真，契约才生效。
   - 每次契约必须附 `human_card`（六句人话审批卡：要干什么 / 能改什么 / 不准碰什么 / 怎么算做完 / 干砸了怎么办 / 基于哪个版本），由 `validate_contract.py` 强制校验禁用技术术语；**给人看的正文只有这六句**，机器字段收进附录，人只回答「行 / 不行 / 改哪句」。
2. **初审靠工具**：AI1 不自行判断代码是否合格，初审结果只认 `scripts/gate_check.sh` 的退出码与 CI 证据包。
3. **终审靠独立视角**：终审在**全新会话**中进行，输入只有「契约 + 证据包 + diff + 门禁日志」，**不继承**需求讨论的闲聊上下文；输出同样遵守「人决策不翻译」——正文只给四句人话结论卡 +「请只回答：合并 / 不合并」，技术核验明细收进附录，人不必读懂证据行号也能拍板。

## 流水线

```
人 + AI1 对话对齐
  → AI1 输出任务契约（CONTRACT_PROMPT.md）
    （同时输出 human_card 人话审批卡；缺卡或夹技术术语直接拒收）
   → validate_contract.py 机器校验（对照治理契约 contract.yaml）
  → 人审批（owner_approval: true）
  → AI2 执行（仅允许契约内文件）
  → CI 硬门禁初审 → 生成 ai1-evidence-package
   → 独立新会话 AI1 终审（FINAL_REVIEW_PROMPT.md，人话结论卡 + 附录三态明细）
  → 人拍板合并
```

## 两层契约（重要区分）

| 层次 | 文件 | 谁改 | 作用 |
|------|------|------|------|
| 治理契约 | 仓库根 `contract.yaml` | 仅 bootstrap | 长期允许范围、依赖文件、覆盖率与防弱化要求；受 manifest 保护，PR 禁止改 |
| 任务契约 | AI1 每任务产出的 YAML | AI1 生成、人审批 | 单次任务的 `task_id`、`base_commit`、目标、验收标准、文件白名单、回滚方案 |

`validate_contract.py` 强制「任务契约的 `allowed_files` 必须是治理契约 `allowed_files` 的子集」，避免 AI1 越权放宽边界。

## 用法

```bash
python ai1/validate_contract.py ai1/task-contract.example.yaml
```

终审时把 `FINAL_REVIEW_PROMPT.md` 作为系统提示词，在**新会话**中连同 CI artifact `ai1-evidence-package` 一起提交。

`task-contract.example.yaml` 的 `base_commit` 与 `manifest.json` 同步维护：main 前进后若需本地示例校验通过，用 `--base-commit <当前 main SHA>` 覆盖期望值，或按 bootstrap 流程更新这两个文件（示例契约仅作格式样例，不参与 CI 门禁）。
