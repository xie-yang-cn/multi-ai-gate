# Codex 桌面端开工包 — multi-ai-gate

> 用途：在 Codex 桌面端打开仓库 `D:\DSH\多AI协同`，把下面的「开工提示词」原样粘贴给 Codex，即可从当前进度继续。
> 上下文锚点：先让 Codex 读仓库根目录 `PROJECT.md`（本包内容与之对齐）。
> **状态更新（2026-12-28）**：第一段开工提示词已由 Codex 桌面端完成，产出 `3aa3f37`（requirements.txt）与 `dcf25c7`（CI 信任根加固、去 continue-on-error、重算 manifest.json），均已推送至 `feat/baseline-green`。两份 PROJECT.md 已同步为同一版本并更新进度。现在只需你在 GitHub 开 PR 触发首次 CI；下方第一段提示词仅作历史留档，不再重复执行。

---

## 一、给 Codex 的开工提示词（直接复制）

```text
先读仓库根目录 PROJECT.md，恢复 multi-ai-gate 项目的上下文（目标、三条铁律、三件套、信任根设计与当前进度）。

当前状态：仓库 xie-yang-cn/multi-ai-gate，分支 feat/baseline-green，SSH 认证已通，workflow 已注册；requirements.txt 已由 Codex 补上（pyyaml、pytest、pytest-cov）但尚未提交。第一次 CI 还没跑过，continue-on-error: true 与 PR 可篡改 workflow 两个洞未补。

本轮只做「D 阶段：门禁可信化 + 首次实跑准备」，按以下顺序执行，每步完成后用 git diff 自证，不要跳步：
1. 提交 requirements.txt（同时确认 .gitignore 已忽略 *.log、coverage.xml、diff_cover_report.html、__pycache__ 等测试产物，避免污染证据包）。
2. 去掉 .github/workflows/gate_check.yml 中 Run Gate Check 的 continue-on-error: true，让门禁失败真正使 job 变红；保留 Generate/Upload AI1 Evidence Package 的 if: always()。
3. 落地 v6+ 信任根加固（PROJECT.md §4 与 §6 未落地项，会话讨论稿导出 txt L4786、L4813-4827 有参考配置）：
   - 触发改为 pull_request_target（branches: [main]），permissions: contents: read；
   - checkout@v4 显式 ref: ${{ github.event.pull_request.head.sha }}、fetch-depth: 0、persist-credentials: false；
   - 新增 Restore & Verify Trust Root 步骤：比对 base.sha 与 head.sha 的 .github/workflows/、manifest.json、scripts/gate_check.sh、scripts/generate_manifest.py、contract.yaml，若核心文件被 PR 改动则直接 exit 1；并从 base 恢复这些文件；
   - Install dependencies 从 base 读 requirements.txt（git show $BASE_SHA:requirements.txt），锁定 diff-cover==9.2.1、flake8==7.0.0；
   - 重算 manifest.json 哈希（python scripts/generate_manifest.py）使其与改后的 workflow 一致。
4. 静态自检：bash -n scripts/gate_check.sh；核对 YAML 语法；用 git diff 逐行核对，确认没有偷偷改动门禁逻辑或放宽检查。
5. 提交并推送 feat/baseline-green（SSH 已配置），报告 commit 号与 diff 摘要，并给出开 PR 的链接：https://github.com/xie-yang-cn/multi-ai-gate/compare/main...feat/baseline-green

约束：
- 不要修改 scripts/gate_check.sh 的检查规则、contract.yaml 的 allowed_files/forbidden_files 或测试弱化正则；
- 不要提交导出 txt、PROJECT.md 或任何临时文件；
- 不要声称「已跑通 CI」——真实 Actions 运行必须由我开 PR 触发，你只做静态检查与推送；
- 报告只认工具输出与 git diff，不认口头确认。
```

---

## 二、首跑之后再粘贴的第二段提示词

等你在 GitHub 上开 PR、跑完第一次 CI 后，把 Actions 日志和 artifact 内容贴给 Codex，并附上：

```text
这是首次 PR 的真实 CI 日志与 ai1-evidence-package 内容（见下方粘贴）。
请按 PROJECT.md §7 的观察点逐项核对：Run Gate Check 状态、ci_exit_code.txt、changed_files.txt 是否混入测试产物、artifact 是否完整上传。
若有问题，只修最小必要范围并给出 git diff；修复后等我再开 PR 验证，不要自行声称通过。
```

---

## 三、GitHub 上需要你手动做的三件事（Codex 不能代替）

1. **开 PR 触发首次 CI**：<https://github.com/xie-yang-cn/multi-ai-gate/compare/main...feat/baseline-green>，标题 `chore: establish CI gate baseline`。0 runs 是正常的，workflow 只监听 PR→main。
2. **配置 main 分支保护**（Settings → Branches → Branch protection rules）：
   - Require status checks to pass before merging：勾选 `gate-check`
   - Require review from Code Owners
   - Do not allow bypassing the above settings（确保 AI2 token 无法直接 push）
3. **跑 5 个对抗小任务验证拦截**（导出 txt L7154-7164）：弱断言 `assert len(x) >= 0`、空测试 `def test_empty(): pass`、范围外修改、依赖变更、证据包完整性。基线 PR 建议带一行业务代码 + 一个正常断言。已知边界：多行空测试单行正则拦不住，留待 AI1 终审补语义层。

---

## 四、后续阶段（D 全绿后再开工）

- **E. AI1 原型**：对话剥离闲聊 → 自动生成 contract.yaml → 终审开全新会话只吃证据包（三态结论：通过 / 驳回 / 证据不足需补充，严禁默认通过）。
- **F. AI2 接入**：解析契约派活、触发硬门禁、双上限重试（`max_retries=3`、`max_total_retries=5`），状态由编排器/CI 维护、AI2 只读；最后在 `feat/baseline-green` 上写第一个真实功能跑通闭环。

---

## 五、实测备注（本会话已确认）

- Codex CLI：`codex-cli 0.180.0`，已配置本地代理 `http://127.0.0.1:15721/v1`（模型 `doubao/qwen4-max`），无需额外登录；实测 `codex exec -C 'D:\DSH\多AI协同' --sandbox workspace-write` 能读 PROJECT.md 并落盘文件。
- 命令行模式下需以完全权限运行以绕过 `C:\Users\15107\.codex` 临时目录权限拒绝；桌面端若报同类 `拒绝访问 (os error 5)`，需检查该目录权限。
- 仓库当前 git 状态：分支 `feat/baseline-green`；未跟踪文件 `requirements.txt`（Codex 新建）、`PROJECT.md`、导出 txt；无已提交的新改动。
