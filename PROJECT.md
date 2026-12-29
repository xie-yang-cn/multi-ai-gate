# PROJECT.md — multi-ai-gate

> 本文件是「多 AI 协作」项目的跨会话记忆锚点。
> **任何新会话 / 换任何模型，第一句话先让它读这个文件**，上下文即可恢复。
> 最后更新：2026-12-29 03:33（**AI1 协议正式入库 main `c4c4ce5`**：5 个协议文件从 `.memsearch/ai1/` 提升到仓库根 `ai1/` 并纳入 8 项 manifest 信任根，workflow `CHANGED_CORE` 与 `contract.yaml` `forbidden_files` 同步扩到 `ai1/`，示例契约解除 main-tip 绑定以免每次 bootstrap，bootstrap 后重建 main 保护并 GH006 复核；PROJECT.md 同步经 PR #18 全绿 run `52369177815` 合入 main `72aeb95`；此前已完成第 6 阶段端到端实跑闭环：AI1 契约 `add-quadruple` 人话卡审批 → 执行实现 → PR #15 CI 全绿 → 独立会话终审「通过」→ 人拍板合并 main `efab77e`；协议升 v0.2，终审也只给人话结论卡 + 附录三态明细，并补录 CI 全量日志作覆盖率/信任根凭据；§0 总览经 PR #14 同步，human_card 经 PR #16 同步。初稿整理自会话导出全文 `AI协作场景方案-20261223041106.txt`，实测 10368 行 / 310,922 字符 / 450,901 字节，UTF-8，PowerShell .NET 口径；2026-12-25 已判读原会话导出截图 25 张——txt/PDF 导出均不含图片，直链取自千问分享页——增量补录进 §1/§6/§7/§8；2026-12-27 Codex 桌面端按开工提示词完成 CI 信任根加固）

---

## 1. 一句话目标

让多个 AI（主控 + 执行）协同开发**同一个代码库**，用 **CI 当客观裁判**拦截不合格代码，并留存证据包供事后独立审查。

起点诉求（项目最初的原话）：
> "我和 AI 沟通，沟通完确定方案，然后 AI 再去命令其他 AI 干活；但和我沟通的 AI 不干活，它唯一的任务是给其他 AI 派活并验收。"

> 该诉求的最早出处为千问会话「AI协作场景方案」（截图留存）：首提表述为「我想到一个场景：我和AI沟通，沟通完之后确定了方案，然后AI再去命令其他AI干活」，当时 AI 建议用 LangChain/CrewAI 搭「主控 Agent（编排器）+ 执行 Agent」架构，本项目由此发起。

即典型的 **主控 Agent（Orchestrator）+ 执行 Agent** 的多智能体协作模式。CI 门禁是这套模式的「安全网」，目前是整个系统里最先落地的一环。

---

## 0. 六阶段总览（进度表统一口径）

早期会话里的进度表把「对抗实测」和「AI1→AI2」合在第 6 格，且 12-28 上午的截图保留了「门禁三处修复待推 / AI1、AI2 未开工」的旧口径。下表为 2026-12-29 对齐后的权威口径，与 §7 逐条 checklist 一致：

| 阶段 | 名称 | 状态 | 关键证据 / 当前边界 |
|---|---|---|---|
| 1 | 定架构规则 | ✅ | 三条铁律 + 角色分工（§2）；契约/门禁/证据包三件套（§3） |
| 2 | 仓库与 CI 基线 | ✅ | `xie-yang-cn/multi-ai-gate`，workflow 注册、manifest 三哈希、信任根加固 |
| 3 | 首次真实 CI 验证 | ✅ | PR #3 全绿（run `52162783447`，4 passed，增量覆盖率 100%），合入 main `841f0eb` |
| 4 | 修门禁缺陷跑全绿 PR | ✅ | PR #4 CRLF 修复、PR #5 恢复 requirements.txt；后由 `6ce3a18` 补 AST 检测与基准修复，PR #12 全绿+证据包完整合入 `6751f94` |
| 5 | 锁死合并边界 | ✅ | 仓库转 public + main 分支保护（PR + `gate-check` required + Do not allow bypassing；Required approvals 关，避免单人自锁），GH006 直推被拒实测 |
| 6 | 对抗实测 → AI1 → AI2 | ✅ | 对抗 PR #6–#10 已跑完（弱断言/空测试/越权/依赖均按预期红，AST 真机命中 run `52165656030`/`52219884798`）；门禁三处修复已推入 main `6ce3a18`；**AI1 协议 v0.2 已正式入库**（仓库根 `ai1/`，5 文件纳入 manifest 8 项信任根，main `c4c4ce5` bootstrap）：契约 `human_card` 人话审批卡 + 校验器禁用技术术语 + 终审人话结论卡 + 附录三态明细；**AI1 端到端实跑闭环**：`add-quadruple` 契约人审通过 → PR #15 CI 全绿 run `52365512811` → 独立新会话终审「通过」→ 人拍板合并 main `efab77e`；**AI2 执行外壳与编排冒烟闭环**：选定 `codex exec`（`dsh headless` 与本机 8326 网关协议不兼容），`D:\DSH\ai2-orchestrator\run.py` 驱动 `quintuple` 契约 → PR #21 CI 全绿 run `52389993638` → 独立新会话终审「通过」→ 人拍板合并 main `95d5675`。`--publish` 接低权限 PAT 自动推分支开 PR（PR #24 CI 全绿 + 独立新会话终审通过 + 人拍板合并 main `b525aa7`），直推 main 被 GH006 拦截实测；按既定决定**不做 Code Owners 强审**（单人维护者，终审靠独立新会话 AI1 人话结论卡 + 人拍板） |

第 6 阶段闭环路径已验证：`AI1 出契约（人话卡）→ 人审批 → 执行 Agent 写第一个真实功能 → CI 全绿并产出证据包 → 独立新会话 AI1 终审（人话结论卡）→ 人拍板合并`。

---

## 2. 核心架构（已定方案）

采用 **「方案二为主、吸收方案一分层隔离」** 的协调者-执行者架构，三条铁律由外部对抗审查（DeepSeek）逐轮打磨定型：

- **人做决策，不做翻译**：人只审批「工程契约」与最终合并，不负责把方案翻译成 AI 能懂的格式。
- **初审靠工具，不靠 AI 自说通过**：初审是硬门禁（编译、lint、测试、增量覆盖率、范围/依赖检查），而非大模型主观判断。
- **终审靠独立视角**：终审 AI 开**全新会话**，只看契约 + diff + 门禁日志等证据，不带早期闲聊，避免「护短」。

角色分工：

| 角色 | 职责 | 禁区 |
|------|------|------|
| 你（人） | 对齐需求、审批契约、看终审报告、拍板合并 | 不手工翻译指令 |
| AI1（幕僚/协调者） | 与你脑暴对齐 → 输出《工程契约》；终审时新会话独立审查 | 不写代码、不继承闲聊 |
| AI2（编排器/调度） | 解析契约、派活给执行 AI、触发硬门禁、按上限重试/升级 | 不改代码/门禁/manifest/CI，只读日志+计数 |
| 执行 AI | 按契约写代码并提交 | 不做决策 |
| CI（GitHub Actions） | 跑硬门禁、留证据包、校验信任根 | —— |
| 第二意见（按需，PR #24/#31 试运行） | 双阶段：先盲审证据包，再逐条核对 AI1 附录，只给「通过/驳回/证据不足」 | 不看 AI1 结论、不给合并建议、不改文件 |
| 只读观察员（按需，不进信任根） | 按检查点读过程留痕（①契约审批完 ②PR+CI 完 ③终审结论出 ④合并后），只输出「规则偏离清单」 | 不评代码、不给合并建议、不替人总结决策、不改文件/信任根 |

流水线闭环：
`你+AI1 对齐 → 产出契约 → 你审批 → AI2 执行 → 硬门禁初审 → 独立 AI1 终审 → 你合并`
失败重试：AI2 内部 `max_retries=3`；含终审驳回的全局 `max_total_retries=5`，超限熔断升级给人。
观察员提示词见 `.memsearch/ai1/OBSERVER_PROMPT.md`；PR #24 四检查点试运行报告见 `.memsearch/ai1/evidence-pr24/observer-report.md`（查出 1 项过程偏离：`Check Gate Result` 恒假，已由 `c845a58` 修复；另列 5 处留痕缺口）。第二意见提示词见 `.memsearch/ai1/SECOND_REVIEW_PROMPT.md`。

---

## 3. 三件套核心产物

1. **工程契约 contract.yaml**（AI1 生成、人审批，唯一执行输入，机器可读）
   关键字段：`task_id`、`base_commit`、`risk_level`、`max_retries`、`max_total_retries`、
   `allowed_files`（白名单，支持 glob）、`forbidden_files`（含 gate/CI/manifest/contract 自身）、
   `test_command`、`rollback_plan`。
2. **硬门禁脚本 scripts/gate_check.sh**（只读 `chmod 444`，AI2 禁改）
   六步：① 防篡改（外部 manifest 哈希）② 解析契约 + 统一变更集（含未跟踪文件，先查 forbidden 再查 allowed，glob 匹配）③ `compileall` ④ 仅对变更 py 文件 flake8 ⑤ 防测试弱化（遍历所有变更测试文件，比对 test 函数数/断言数、skip/xfail）+ 依赖 diff 检查（requirements*/pyproject/lock/package.json，看是否新增包）⑥ 统一执行契约 `test_command` + `diff-cover --fail-under=80`。
3. **终审输入包 / Evidence Package**（传给独立会话 AI1）
   含：契约、完整 diff、变更文件列表、测试文件 diff、依赖 diff、门禁日志、覆盖率摘要、信任根校验结果、门禁退出码。终审结论三态：`通过 / 驳回 / 证据不足需补充`，**严禁默认通过**。

---

## 4. 信任根（Trust Root）设计——本项目最关键的安全结论

「谁裁判谁」如果不自洽，整套门禁就是纸糊的。演进中暴露并修复的核心洞：

- **契约自哈希悖论**：把 `contract_hash` 写进 contract.yaml 自身永远校验不过（哈希值改变文件内容）。→ 哈希剥离到**外部 manifest.json**。
- **PR 内自洽篡改洞**：若 CI 跑 PR 自带的 gate_check.sh/manifest，AI2 可在同一 PR 同时改契约+manifest+门禁使三者哈希自洽蒙混过关。→ **CI 必须从受保护的 main 分支读取 manifest/gate**，或在第一步校验这些可信文件与 base 完全一致，不一致直接 fail。
- **CODEOWNERS 不是安全边界**：它只在合并时通知，不阻止 PR 检查阶段。→ 必须开**分支保护**：Require status checks（`gate-check`）+ Require review from Code Owners + Do not allow bypassing；并限制 AI2 token 权限（不能 push 受保护分支）。**单人维护者的实操注意**：若同时开启「禁止 bypass」与「要求人工审批」，本人无法批准自己的 PR 会把自己锁在外面；可选方案是 Required approvals 设 0（只保留状态检查+禁止绕过）、保留一个可绕过账号、或由独立 AI1 终审账号担任审批者。另：经典分支保护中的「Restrict who can push to matching branches」是组织账户专属，Pro 个人版不含，但上述三条核心规则 Pro 均支持。
- **.ai_state.json 重试计数**：放在工作区 AI2 可改，熔断可绕过。→ 状态由**编排器/CI 维护**，AI2 只读。
- **manifest 签名**：GPG/HMAC 验签；最低要求「manifest 只能从 main 读、PR 不能改」。

---

## 5. 版本演进（每轮经外部对抗审查 + 评分）

| 版本 | 评分 | 关键修复 / 暴露的问题 |
|------|------|----------------------|
| v1 | 85 | 契约剥离闲聊、初审硬门禁、终审新会话；但 diff 命令有逻辑 bug、globstar 依赖、全局覆盖率误伤、缺机器可读字段 |
| v2 | 88 | 加 YAML 元数据、compileall、只 lint 变更文件、max_retries；但门禁没真解析契约、覆盖率未进门禁、防弱化太晚、防篡改不足 |
| v3 | 85 | 加全局熔断、diff-cover；但**契约自哈希必挂**、grep 解析 YAML 脆弱、空格分词、弱化检查只覆盖单文件 |
| v4 | 90 | 哈希剥离到外部 manifest、Python 解析 YAML、依赖+弱化检查；但 **`$BASE` 未定义会挂**、eval 注入风险、未跟踪文件漏检、manifest 信任根不够硬 |
| v5 | ~90 | 定义并 export BASE、统一变更集、去 eval 改 shlex、YAML 按行切块、弱化检查遍历全部测试文件；信任根仍不足 |
| v6 | 90 | 引入 GitHub Actions + CODEOWNERS、AI2 提示词加 .ai_state.json 与权限边界；但「PR 改 manifest + 跑 PR 门禁」洞未补，manifest 签名是 echo 占位 |
| v6+ | —— | CI 从受保护 main 读 manifest/gate 并校验与 base 一致、state 交编排器、分支保护 required review —— **方向定型，待实跑验证** |

---

## 6. 技术栈与 CI 配置

- **语言/框架**：Python 3.10+；门禁脚本为 bash + 内嵌 python3（范围/依赖 YAML 解析、AST 检测空测试/弱断言），测试与覆盖率用 pytest --cov + diff-cover。
- **CI 平台**：GitHub Actions。工作流 `.github/workflows/gate_check.yml`，name `Gate Check`（L1；「Gate Check Pipeline」只是会话早期草稿名，未提交进仓库）。
- **触发条件**：`on: pull_request → branches: [main]`（L2-4；**只监听 PR，不监听 push**）。是 `pull_request` 而非 `pull_request_target`：运行用的是 **PR 分支自带的 workflow 定义**，另配 `checkout@v4` + `ref: ${{ github.event.pull_request.head.sha }}`、`fetch-depth: 0`、`persist-credentials: false`，且由 `Restore & Verify Trust Root` 按 base 恢复核心信任文件再验哈希。
- **当前 main 版（最新 `28a4bc9`；核心信任文件由 `c4c4ce5` AI1 协议入库 bootstrap + `6ce3a18` 门禁修复定型）实际配置**：`on: pull_request → branches: [main]`、`permissions: contents: read`；`checkout@v4` + `ref: ${{ github.event.pull_request.head.sha }}`、`fetch-depth: 0`、`persist-credentials: false`；`setup-python@v5`（3.10）；`Restore & Verify Trust Root`（比对 base/head 核心信任文件，覆盖 `.github/workflows/`、`manifest.json`、`scripts/gate_check.sh`、`scripts/generate_manifest.py`、`scripts/verify_manifest.py`、`contract.yaml`、`ai1/`，有改动 `exit 1`，否则从 base 恢复并 `python scripts/verify_manifest.py`）；`Install dependencies`（`git show $BASE_SHA:requirements.txt > base_requirements.txt` + 锁 `diff-cover==9.2.1`、`flake8==7.0.0`）；**`Export Base Commit` 独立 step**（`echo "BASE_COMMIT=${{ github.event.pull_request.base.sha }}" >> "$GITHUB_ENV"`）；`Run Gate Check`（仅 `bash scripts/gate_check.sh`，无 `continue-on-error`）；`Generate/Upload AI1 Evidence Package`（`if: always()`，均以 `BASE_SHA` 做 diff）；`Check Gate Result`（`steps.gate.outcome == failure` 则 `exit 1`）。`contract.yaml` `allowed_files` 为 `src/*.py`、`tests/*.py`、`PROJECT.md`，新增 `forbidden_files` 锁定 `.github/workflows/*`、`manifest.json`、`scripts/*`、`contract.yaml`、`requirements.txt`、`ai1/*`；manifest 8 项哈希由 `python scripts/generate_manifest.py` 维护（当前 main 版见 `manifest.json`，`ai1/validate_contract.py` 对 `task-contract.example.yaml` 跳过 main-tip `base_commit` 绑定，真实任务契约仍须按当前 main SHA 填写，避免示例契约每次 main 前进都要 bootstrap）；`.gitignore` 忽略 `ai1-evidence-package/` 与 `ai1/task-contract.*.yaml`（保留 `ai1/task-contract.example.yaml`），`scripts/gate_check.sh` 变更集过滤 `^ai1-evidence-package/`；`scripts/gate_check.sh` 工作副本必须保持 LF 换行，Windows `core.autocrlf=true` 会转成 CRLF 导致 heredoc 行号偏移。
- **当前 main 最新 commit `28a4bc9`**（Merge PR #28）：业务代码在 `6751f94`（Merge PR #12）后未增新函数，main 上 `src/calculator.py` 含 `multiply`/`triple`/`quadruple`/`quintuple`/`sextuple`（其中 `quadruple` 见 `efab77e`、`quintuple` 见 `95d5675`、`sextuple` 见 `b525aa7`）；测试文件顶部用 `sys.path.insert(...)` 引导路径并加 `# noqa: E402` 以兼顾 pytest 导入与 flake8。
- **主要 steps**（依仓库实际，gate_check.yml 行号）：
  1. checkout@v3 + `fetch-depth: 0`（L9-11；**无** `persist-credentials: false`）；
  2. setup-python 3.10（L12-15）；
  3. Install dependencies：从 base 读 `requirements.txt`（`git show $BASE_SHA:requirements.txt > base_requirements.txt`）+ `pip install diff-cover==9.2.1 flake8==7.0.0`（当前版 L29-33）。diff-cover 实锁 **9.2.1**（「8.0.3」只是会话早期草稿值，未提交），flake8==7.0.0；2026-12-25 查询 PyPI 核实均存在且未被 yanked。`requirements.txt` 已于 commit `3aa3f37` 补交（pyyaml / pytest / pytest-cov，符合导出 txt L7144）；
  4. Run Gate Check：写 `BASE_COMMIT=origin/main` 后执行 `bash scripts/gate_check.sh`，`continue-on-error: true`（L20-25）；
  5. Generate AI1 Evidence Package（`if: always()`，L26-35）→ Upload artifact `ai1-evidence-package`（`if: always()`，L36-41）→ Check Gate Result：gate outcome 为 failure 则 exit 1（L42-46）。

  **以上为 2026-12-25 基线版（commit `4f3b9f0`）的记录**（其 `checkout@v3`、`BASE_COMMIT=origin/main`、`continue-on-error: true` 均已过时）；2026-12-27 Codex 桌面端按开工提示词完成加固（commit `dcf25c7`），当时 `feat/baseline-green` 版要点（此后又演进至上文「当前 main 版」，其中触发已改回 `pull_request`）：
  - 触发改为 `pull_request_target: branches: [main]`，`permissions: contents: read`；
  - `actions/checkout@v4` 显式 `ref: ${{ github.event.pull_request.head.sha }}`、`fetch-depth: 0`、`persist-credentials: false`；
  - `setup-python@v5`；新增 `Restore & Verify Trust Root`：比对 base/head 的 `.github/workflows/`、`manifest.json`、`scripts/gate_check.sh`、`scripts/generate_manifest.py`、`contract.yaml`，有改动则 `exit 1`，否则从 base 恢复；
  - Install dependencies 从 base 读 requirements.txt 并锁 `diff-cover==9.2.1`、`flake8==7.0.0`；
  - `Run Gate Check` **已去掉 `continue-on-error: true`**，保留 `Generate/Upload AI1 Evidence Package` 的 `if: always()`，`upload-artifact@v4`；`Check Gate Result` 仍按 `steps.gate.outcome == failure` 退出 1；
  - `manifest.json` 中 `.github/workflows/gate_check.yml` 哈希已重算为 `584c97eeb66308da87c51c52171804efed5ca037402113ce477822b014dcdd84`，与磁盘文件 SHA256 逐字一致（contract.yaml `d40f0c67…`、gate_check.sh `2ec3198a…` 亦一致）。
- **截图核对**：2026-12-25 已用原会话导出截图中的 gate_check.yml 编辑器全文截图逐字核对基线版（含 `continue-on-error: true`、`ail-evidence-package` 拼写、`BASE_COMMIT=origin/main`）；该截图对应历史版本，非当前加固版。
- **⚠ 仍未落地项**：
    1. ~~分支保护三项尚未配置~~ **已完成（2026-12-28）**：仓库切 **public**（免费解锁分支保护，无需 Pro/Team），重建 classic branch protection `main`：Require a pull request before merging、**Require approvals 不勾选**（单人维护者避免自锁）、Require status checks to pass（`gate-check` GitHub Actions）、Require branches to be up to date、Do not allow bypassing；直推实测 `GH006: Protected branch update failed ... Changes must be made through a pull request / Required status check "gate-check" is expected`。注意经典分支保护中的「Restrict who can push to matching branches」仍是组织专属；若改回私有仓库，Free 不强制执行，Pro（$48/年）可解（见 §4）。按既定决定不开 Code Owners 强审（单人维护者，终审靠独立新会话 AI1 + 人拍板）。
    2. ~~首次 CI 真实运行尚未发生~~ **已完成**：PR #3 run `52162783447` 全绿（见 §7）。
    3. ~~`origin/main` 两套基准隐患~~ **已消除**：`BASE_COMMIT` 拆 `Export Base Commit` 独立 step，与证据包 diff 统一用 `${{ github.event.pull_request.base.sha }}`；`6ce3a18` 后 CI 日志打印 `Base Commit: 6ce3a18...` 精确 base SHA。

---

## 7. 落地执行现状

- 仓库：**https://github.com/xie-yang-cn/multi-ai-gate**
- 工作区：`D:\DSH\多AI协同`（DSH 沙箱内运行）
- 本地 git 问题根因：沙箱完整性级别不允许进程写 `.git/HEAD.lock`（普通 cmd 直接 `git checkout -b` 报 `cannot lock ref 'HEAD'`）→ 在 DSH 沙箱内重建解决。沙箱外 cmd 曾尝试 `icacls D:\DSH\多AI协同\.git /grant 15107:F /t /c /q`（成功处理 68 个文件）+ 手动 `mkdir .git\refs\heads\feat`，仍报 `feat/baseline-green.lock': Permission denied`；期间工作区还残留过名为 `System.IO.FileStream` 的未跟踪杂物文件（命令误落盘产物）。
- 认证演进：先走 HTTPS+PAT——PAT(classic，Expiration 30 days) 未勾 `workflow` scope 时推送被 GitHub 拒：`refusing to allow a Personal Access Token to create or update workflow '.github/workflows/gate_check.yml' without 'workflow' scope`（推的正是 CI 文件）；补勾 scope 后 `main` 首推成功（17 objects, 3.80 KiB）。随后切 **SSH**（`ssh -T` 返回 "Hi xie-yang-cn! You've successfully authenticated, but GitHub does not provide shell access."），`feat/baseline-green` 分支推送成功且 GitHub 返回开 PR 链接，此后 push 不再需要输 token。cmd 推送全程反复出现 `fatal: Access to the path 'C:\Users\15107\AppData\Local\Temp\system-commandline-sentinel-files' is denied` 前缀警告，但不阻断推送（objects 照常写出），属噪音非故障。

### 当前进度 checklist

- [x] GitHub 仓库创建（xie-yang-cn/multi-ai-gate）
- [x] 本地 .git 权限/重建问题已解决
- [x] `.memsearch/` 运行时文件取消跟踪（commit `4dfee7d`）
- [x] main 分支推送（含 `4f3b9f0` init CI gate check baseline、`b8505b0`）
  - 注：三个 commit 号均经本地 `git log` 核实存在（`4f3b9f0`=init CI gate check baseline、`b8505b0`=ignore .memsearch directory、`4dfee7d`=untrack .memsearch runtime files）；`4f3b9f0`/`b8505b0` 在 main，`4dfee7d` 仅在 `feat/baseline-green`。标识符来源为仓库 git log，非导出文本。
- [x] 开发分支 `feat/baseline-green` 已推到远程并设跟踪关系
- [x] SSH 认证配置完成
- [x] Gate Check workflow 已被 GitHub 识别（已注册）
- [x] `requirements.txt` 补交（commit `3aa3f37`，Codex 桌面端）
- [x] CI 信任根加固 + 去 `continue-on-error`（commit `dcf25c7`，Codex 桌面端；manifest.json 哈希已重算并逐字核对）
- [x] 跨会话记忆锚点 PROJECT.md + CODEX-开工包.md 入库（commit `cc898bb`）
- [x] workflow 触发条件与 main 对齐 `on: pull_request`（commit `5682759`）+ PR #2 合入 main（commit `04d90aa`）
- [x] 修复 Windows CRLF 导致的 manifest 哈希不匹配（PR #4 / commit `e3cd312`，合入 main `803b771`）：`generate_manifest.py`/`verify_manifest.py` 均对 `\r\n` 归一化后算 SHA256
- [x] 恢复 main 丢失的 `requirements.txt`（PR #5 / commit `8fc2f57`，合入 main `73d06f0`；该文件在 PR #2 基线合入时意外丢失，导致 CI `Install dependencies` 报 `fatal: path 'requirements.txt' does not exist in '803b771...'`）
- [x] **首次 CI 运行验证**（PR #3 / commit `377bc4b` → `a974d80`；Actions run `52162783447`，job `161299381641` 全绿 succeeded in 20s，`4 passed`，增量覆盖率 100%）← **已突破**
- [x] **首个全绿业务 PR #3 合入 main `841f0eb`**（新增 `src/calculator.py:multiply` 与 3 个测试；本地以 `BASE_COMMIT=73d06f0` 复跑 `gate_check.sh` 退出码 0）
- [x] **配置 main 分支保护并实测 GH006 拦截**（2026-12-28，仓库改 public 解锁；PR + `gate-check` required + 分支最新 + Do not allow bypassing；Required approvals 关避免单人自锁；按既定决定不开 Code Owners 强审（终审靠独立新会话 AI1 + 人拍板））
- [x] **核心信任文件自举修复（commit `6ce3a18`）**：临时删 main 保护 → 推 `6ce3a18`（AST 检测空测试/弱断言 + `Export Base Commit` 独立 step + manifest 重算）→ 重建保护。原因：分支保护「禁绕过 + 必 PR + gate-check 必过」与 `Restore & Verify Trust Root`「PR 禁止改核心文件」构成自举悖论，核心文件只能 bootstrap 推入 main。
- [x] **契约放开 `PROJECT.md`（bootstrap）**：`contract.yaml` `allowed_files` 加入 `PROJECT.md` 并重算 manifest（`b4c9e2c4…`），使跨会话记忆锚点可通过普通 PR 同步；此前 PR #11 仅改 PROJECT.md 被 `gate_check.sh` 判「修改了未授权文件: PROJECT.md」（run `52219209606`）而关闭。
- [x] **AST 空测试拦截 GitHub 真机复核通过**：PR #7 `adv/empty-test` 合并 `origin/main` 后重跑（run `52219884798` / job `161483068853`），第 3 步「测试弱化检查」命中 `错误：检测到新增的空测试 (tests/test_calculator.py:34 test_empty_gate)！`，`Base Commit: 86685fa995e58e8c0851f318f89ad808052a8e0d`。
- [x] **「全绿业务 PR + 证据包完整」组合实测通过**：PR #12 `feat/add-triple-clean`（`165b46a` + `a4ab539`），run `52220518154` / job `161485099586` **Success in 24s**：`Base Commit: 86685fa...`、范围/编译/AST/Lint 全通过、5 passed、diff-cover `src/calculator.py (100%)` Total 2 lines Missing 0、Artifacts 1；`gh pr merge 12 --merge` 合入 main `6751f94`（git 合并提交）。PR #12 首跑因测试文件 import 在 `sys.path.insert` 后触发 flake8 E402 失败，加 `# noqa: E402` 修正。
- [x] **5 个对抗小任务实测（PR #6–#10）**：弱断言/范围外/依赖变更均按预期红；空测试单行正则放行（已证实已知边界）；证据包上传链路已验证（6 个文件齐全，`if: always()` 生效），但「干净业务变更全绿 + 证据包完整」组合待补测。暴露待修缺陷：① 追加代码时 flake8 E302 先于语义检查触发，掩盖真实拦截原因；② **真实 CI 基准 bug**：`.github/workflows/gate_check.yml:42` 在 `Run Gate Check` 同一步写 `$GITHUB_ENV` 并立即跑 `gate_check.sh`；GitHub 语义是「创建变量的那一步读不到新值」，故本步 `$BASE_COMMIT` 为空、`$BASE_SHA` 未设置，`gate_check.sh:3` 回退到 `origin/main`，日志打印 `Base Commit: origin/main`，且第 1/4/5 步的 diff 与 `diff-cover --compare-branch` 全部以 `origin/main` 为基准。这 5 个 PR 的 base 恰好等于当时 `origin/main`（`3d8e826`），结果仍有效；但 main 前进后，base 落后的 PR 会用错基准。
- [x] **AI1 协议 v0.2 正式入库（main `c4c4ce5`，bootstrap）**：由 `.memsearch/ai1/` 提升到仓库根 `ai1/`：CONTRACT_PROMPT.md（对话→人话审批卡+任务契约）、validate_contract.py（机器校验+禁用技术术语+示例契约豁免 main-tip 校验，flake8 0）、FINAL_REVIEW_PROMPT.md（新会话独立终审人话结论卡+附录三态明细）、README.md、task-contract.example.yaml。同步把 5 文件加入 `scripts/generate_manifest.py` / `manifest.json`（8 哈希）、workflow `CHANGED_CORE` 与恢复列表、`contract.yaml` `forbidden_files`；`.gitignore` 忽略运行证据 `ai1-evidence-package/` 与实例契约 `ai1/task-contract.*.yaml`；本地 flake8/pytest/manifest/契约校验全通过。执行 `gh api -X DELETE .../branches/main/protection` 临时删保护 → 推入 main → API 重建经典保护（`enforce_admins=true`、`strict=true`、`contexts=["gate-check"]`、`required_approving_review_count=0`）→ 空 commit 直推实测 `GH006` 拦截成功并 `git reset --hard origin/main` 回滚。PROJECT.md 本轮同步经 PR #18 全绿 run `52369177815` 合入 main `72aeb95`。
- [x] **AI2 执行外壳选定并端到端冒烟通过**：`dsh headless` 走 Anthropic Messages 协议，本机 8326 网关仅提供 OpenAI Chat Completions（`/v1/messages` 等 404、强塞 `DEEPSEEK_API_KEY` 仍 401）；既有 `codex exec` 配置秒通，故分工定为「AI1/终审用 DSH、AI2 写码用 Codex」。编排器 `D:\DSH\ai2-orchestrator\run.py`（读任务契约 → `validate_contract.py` → 核对 `base_commit` → 建隔离分支 → `codex exec --json -s workspace-write -c approval_policy="never"` → 留证据，默认 dry-run）；契约 `.memsearch/ai1/task-contract.ai2-smoke.yaml`（`quintuple(x)`）→ 提交 `cdd49db` → PR #21 CI run `52389993638` 全绿（17s、7 passed、diff-cover 100%）→ 独立新会话终审「通过」→ 人拍板合并 main `95d5675`。
- [x] **AI2 低权限 token 落地（2026-12-29）**：fine-grained PAT `multi-ai-gate-ai2-pr-only`（ID `25741573`，限 `xie-yang-cn/multi-ai-gate` 单仓，30 天有效至 2027-01-28）仅 `Contents: Read and write`、`Pull requests: Read and write`、`Metadata: Read-only`；明文写入本机 `D:\DSH\ai2-orchestrator\ai2_pat.txt`（不入 Git、不发聊天）。关键实测：**即使 token 持有 Contents 写权限，直推 main 仍被分支保护挡住**（`GH006: Protected branch update failed ... Changes must be made through a pull request / Required status check "gate-check" is expected`，exit=1）。因此「AI2 碰不到受保护 main」由 GitHub 分支保护硬保证，而非仅靠 token scope；此 PAT 仍可用于 AI2 推业务分支与开 PR。
- [x] **AI2 编排器自动推分支开 PR 闭环（2026-12-29）**：`D:\DSH\ai2-orchestrator\run.py` 新增 `--publish`——PAT 经 `git -c remote.ai2-pat-origin.url=...` 临时注入（不写入 `.git/config`，实测 `github_pat_` 0 命中），只提交契约 `allowed_files` 内有实际改动的文件、排除运行前已存在的无关工作区改动、越界改动直接停止，推业务分支并用 `gh pr create` 开 PR（绝不直推 main，合并仍由人拍板）。契约 `ai2-publish-smoke-sextuple`（`sextuple(x)=6*x`）实跑：commit `f54c206` → [PR #24](https://github.com/xie-yang-cn/multi-ai-gate/pull/24) → CI run `52395769917` 全绿 17s → 独立新会话 AI1 终审「通过」（证据包留 `.memsearch/ai1/evidence-pr24/`）→ 人拍板合并 main `b525aa7`（更新分支后重跑 `52397171905` 全绿 20s）。**第二意见复核试运行**（提示词 `.memsearch/ai1/SECOND_REVIEW_PROMPT.md`，双阶段单复核：盲审→逐条核对 AI1 附录，留档 `.memsearch/ai1/evidence-pr24/second-review.md`）：`DeepSeek-V4-Pro-Official` 与 `deepseek-v4.1-flash-1214` 两模型族独立盲审均「通过」，阶段 B 核对 AI1 声明全部属实（flash 仅发现 1 处轻微措辞不符：`f54c206` 是 PR 头提交而非合并提交，不影响回滚可执行性），结论不变；第三模型 `glm-5.4` 启动即 422 失败不计入。非阻断观察（**已修复**）：workflow 末步 `Check Gate Result` 原为 `if [ "success" == "failure" ]` 恒假常通过，真实通过依据是 `gate_check.sh` 五步全绿 exit 0；已由 bootstrap commit `c845a58`（改 `if: always()` + `GATE_OUTCOME != success` 即 `exit 1`、重算 manifest `.github/workflows/gate_check.yml=5214caf4…`）修复并重建分支保护、GH006 复核通过，记录 PR #30 全绿合入 main `8dfa349`。

### 下一步（从全绿基线继续）

1. ~~补强空测试检测~~ **已完成**（`6ce3a18` AST 解析 diff 新增行，覆盖多行空体与弱断言；PR #6 run `52165656030` 已由第 4 步「测试弱化检查」命中 `错误：检测到新增的弱断言 (assert len(...) >= 0)`，不再被 flake8 E302 遮蔽）。
2. ~~检查顺序优化~~ **已完成**（步骤 3 测试弱化检查、步骤 4 Lint 检查）。
3. ~~修正真实 CI 基准 bug~~ **已完成**（`Export Base Commit` 独立 step）。
4. ~~补跑真正全绿的干净业务 PR~~ **已完成**（PR #7 AST 空测试拦截、PR #12 全绿 + 证据包完整并合入 main `6751f94`）。
5. ~~配置分支保护~~ **已完成**（public + classic branch protection，GH006 实测；按既定决定不开 Code Owners 强审，终审靠独立新会话 AI1 + 人拍板）。
6. ~~AI1 原型与端到端实跑~~ **已完成**（v0.2 已正式入库 `ai1/`，main `c4c4ce5`）：`human_card` 六句人话审批卡 + `validate_contract.py` 禁技术术语（示例契约豁免 main-tip 校验）+ `FINAL_REVIEW_PROMPT.md` 终审人话结论卡（正文四句 +「合并/不合并」，附录留档三态明细）+ 证据包补 CI 全量日志作信任根/覆盖率凭据。**实跑记录**：契约 `add-quadruple` 人话卡审批通过 → 执行 `src/calculator.py` 加 `quadruple` 与测试 → PR #15 CI run `52365512811` 全绿（6 passed、增量覆盖率 100%）→ 独立新会话终审先判「证据不足需补充」（证据包缺 coverage.xml 与数值明细），补 `ci_job.log` 后复核「通过」→ 人拍板合并 main `efab77e`。正式入库是一次 bootstrap：删除 main 保护 → 同步 manifest 8 哈希 / `CHANGED_CORE` / `forbidden_files` 推入 main → 重建保护并 GH006 复核。运行证据（`.memsearch/ai1/evidence-pr15/`、`ai1-evidence-package/`）与实例契约仍被忽略，不入 Git。
7. ~~AI2 执行外壳与编排冒烟~~ **已完成**（详见 checklist）：`D:\DSH\ai2-orchestrator\run.py` + 契约驱动 `codex exec`，PR #21 CI 全绿 + 独立新会话终审「通过」+ 人批准合并 main `95d5675`；`--publish` 自动推分支开 PR 已由 PR #24 全链路验证（CI 全绿 → 独立新会话 AI1 终审通过 → 人拍板合并 main `b525aa7`）。
8. **第二意见「有料契约」对照实验通过（PR #31，不合并）**：AI2 编排器按契约 `task-contract.ai2-subtle.yaml` 生成 `septuple(x)=7*x`，人工仅将负数断言弱化为 `assert septuple(-3) < 0`（CI run `52407004857` **gate-check 全绿 25s / 9 passed / diff-cover 100%**，AST 规则不拦 `< 0` 符号断言）。三层独立终审（`DeepSeek-V4-Pro-Official` AI1 + `DeepSeek-V4-Pro-Official` 与 `deepseek-v4.1-flash-1214` 第二意见）**一致驳回**，阻断项均为违反 AC2「断言具体结果」；两个第二意见还抓出 AI1 附录 `test_diff.txt` 行号 off-by-one 与未单独核回滚（次要）。留档 `.memsearch/ai1/evidence-pr31/adversarial-review.md`。结论：终审层能在硬门禁放过处拦下实质测试弱化，但前提是契约明确写出验收口径（如「断言具体结果」）。
9. 历史参考：PR #2（信任根基线）、PR #3（全绿业务 PR，main `841f0eb`）、PR #4（CRLF 修复）、PR #5（requirements 恢复）均已合入；对抗实测 PR #6–#10、PR #31 保留为验证证据，不合并；`.memsearch/PR描述草稿.md` 为 PR #2 的草稿，已完成使命。
10. **只读观察员四检查点试运行（PR #24）**：独立新会话 `trae/DeepSeek-V4-Pro-Official` 按 `.memsearch/ai1/OBSERVER_PROMPT.md` 核对四个检查点，报告留档 `.memsearch/ai1/evidence-pr24/observer-report.md`。结论：**1 项过程偏离**——检查点② `Check Gate Result` 恒假（`if [ "success" == "failure" ]`，已由 `c845a58` 修复）；**5 处留痕缺口**——`owner_approval` 独立回执、`validate_contract.py` 运行凭据、最终合并头 run `52397171905` 全量日志、AI1 终审正文/附录原文、GH006 复核与回滚原始留痕（含 manifest 8 项本地独立重算）；其余检查项无偏离。价值与「第二意见」互补：第二意见复核代码/证据，观察员复核过程留痕与规则遵循。

改动 `scripts/gate_check.sh` / `.github/workflows/gate_check.yml` / `contract.yaml` 等核心文件后必须同步重算 `manifest.json`；**PR 修改核心文件时 `Restore & Verify Trust Root` 会直接拒绝，且 main 分支保护会挡住直推**——正确流程是「临时删 main 保护 → 推 bootstrap commit → 重建保护 → 用普通业务 PR 验证」（见 §8 自举悖论）。

### 对抗实测明细（2026-12-28，基线 `3d8e826`）

| PR | 分支 / 注入内容 | gate-check | 实际拦截点 |
| --- | --- | --- | --- |
| #6 | `adv/weak-assert`：`assert len([1,2,3]) >= 0` | 失败（预期） | 旧版首跑因 flake8 E302 先失败；`6ce3a18` 后 run `52165656030` 由第 4 步「测试弱化检查」命中 `错误：检测到新增的弱断言 (assert len(...) >= 0)` |
| #7 | `adv/empty-test`：`def test_empty_gate(): pass` | 旧版**通过（漏拦）** → 修复后**失败（预期）** | 旧版补空行过 E302 后第 4 步放行——已证实「单行正则不够」；`6ce3a18` 后 run `52219884798` / job `161483068853` 第 3 步命中 `错误：检测到新增的空测试 (tests/test_calculator.py:34 test_empty_gate)！` |
| #8 | `adv/out-of-scope`：新增 `docs/notes.md` | 失败（预期） | 第 1 步 `错误：修改了未授权文件: docs/notes.md` |
| #9 | `adv/dependency-change`：`requirements.txt` 加 `six==1.16.0` | 失败（预期） | 第 1 步 `错误：修改了禁止/依赖文件: requirements.txt` |
| #10 | `adv/evidence-baseline`：干净业务变更（首跑修格式后） | 失败（构造瑕疵，非门禁漏拦） | 首跑 `E302`+`F821 undefined name 'triple'`（追加 `test_triple` 时漏 import）；证据包 6 文件齐全，仅验证 `if: always()` 与上传链路；「全绿 + 证据包完整」组合已由 PR #12 补测通过 |

证据包清单（`ai1-evidence-package` artifact，`if: always()` 失败也上传）：`gate_log.txt`、`business_diff.txt`、`test_diff.txt`、`changed_files.txt`、`ci_exit_code.txt`、`untracked_files.txt`。Artifact 下载链接示例：`https://github.com/xie-yang-cn/multi-ai-gate/actions/runs/52165657131/artifacts/17997549382`。

---

## 8. 踩过的坑与关键结论（防重复踩坑）

- **上下文污染**：人机沟通产生大量闲聊/试错，直接塞给干活 AI 会干扰判断 → 用「工程契约」剥离闲聊，终审开新会话。
- **AI 既当运动员又当裁判**：初审绝不靠 AI 自述通过，必须硬门禁；终审绝不带早期上下文。
- **门禁可被绕过**：测试弱化（删断言/加空测试/skip）、改 CI/manifest/契约、改依赖文件——门禁脚本须只读且从受保护源读取。
- **防死循环**：AI2 内部重试 + 全局重试双上限，超限熔断转人工，否则无限烧 token。
- **成本**：多 Agent 系统 token 约为普通聊天 15 倍；简单任务不必走全套流水线。
- **会话隔离 ≠ 记忆容量**：模型每个会话是独立上下文，跨会话/换实例都「失忆」——所以必须有外部记忆锚点（本文件），而非指望模型记住。
- **导出格式选 txt（有 md 则优先 md）**：原会话实际问的是「word pdf txt json 选哪个」（导出全文 `AI协作场景方案-20261223041106.txt:10343`），当时四选项里没有 md，故在四选一中选 txt（纯文本零损耗、无结构噪音；json 夹带元数据，word/pdf 有格式与排版噪音且长文本易截断）。若导出渠道提供 md，选 md 不比 txt 差且更好：标题层级、代码块围栏、表格等结构会保留，更适合 AI 阅读与整理；两者都同样会丢图片，关键截图仍需单独补发，也都要留意导出器可能附加的 frontmatter/元数据噪音。
- **AI 自述「已修复」不可信，必须逐字 diff 核对**：测试弱化检查正则的 `$` 锚点问题，AI 曾连续 5 轮回复声称「已彻底移除」（导出 txt L4552/L4930/L5262/L5594/L6262 五次自述），实际代码未变，每轮都被下一轮逐字核对推翻（txt L4558/L4937/L5268/L5600/L6268），最终靠人工逐字比对 + `grep -n '\$' scripts/gate_check.sh`（txt L6628）才定位修掉。教训：验证「已修复」只认代码 diff 与工具输出，不认 AI 口头确认。
- **GitHub Actions `$GITHUB_ENV` 同 step 不可见**：`.github/workflows/gate_check.yml:42` 在 `Run Gate Check` 同一步写 `BASE_COMMIT` 到 `$GITHUB_ENV` 又立刻执行 `bash scripts/gate_check.sh`，runner 只在该步结束后注入新变量，本步 `$BASE_COMMIT` 仍为空且 `BASE_SHA` 未设置，`gate_check.sh:3` 回退 `origin/main`——所以真机日志（如 run `52165656030`/`52165657131` step 6）确实打印 `Base Commit: origin/main`，同时第 1/4/5 步也真的用 `origin/main` 做基准，不只是文案问题。官方语义见 [GitHub workflow commands](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-commands#setting-an-environment-variable)："The step that creates or updates the environment variable does not have access to the new value, but all subsequent steps in a job will have access." 排查这类问题必须看真实 Actions 日志：只看本地 `scripts/gate_check.sh:10`（在 `b5b5727` 已正确）会误判为「过期结论」，只看日志又容易误改脚本第 10 行。
- **核心文件自举悖论（2026-12-28/29 实证）**：main 分支保护「禁止绕过 + 必 PR + `gate-check` 必过」叠加 `Restore & Verify Trust Root`「PR 禁止改核心文件」后，任何核心信任文件修复都既不能直推 main（GH006）也不能走 PR（信任根拒绝）。解法只有窗口期「删保护 → bootstrap 推 commit → 重建保护」，本次 `6ce3a18`、`contract.yaml` 放开 `PROJECT.md` 与 `8bc998e` AI1 协议入库即如此落地。删保护有两条路：GitHub Web UI 点确认会触发 sudo 模式（需本人 passkey/密码/验证器认证）；若 `gh auth` token 具备 `repo` scope，可直接 `gh api -X DELETE repos/xie-yang-cn/multi-ai-gate/branches/main/protection` 免 sudo，重建用 `gh api -X PUT .../protection --input -` 传 JSON（PowerShell 用管道传 `$payload`，heredoc `<<<` 会语法错）。
- **契约范围不含文档（2026-12-28 实证）**：`contract.yaml` `allowed_files` 原本只有 `src/*.py`、`tests/*.py`，因此 PR #11 仅改 `PROJECT.md` 也被 `gate_check.sh` 判「错误：修改了未授权文件: PROJECT.md」而失败（run `52219209606`），PR 已关闭。已通过 bootstrap 把 `PROJECT.md` 加入 `allowed_files` 并重算 manifest；`PROJECT.md` 是记忆锚点而非信任根（信任根仍由 manifest 保护 `contract.yaml` 本身）。
- **Windows `core.autocrlf=true` + bash heredoc 行号陷阱**：`gate_check.sh` 被 Git 检出为 CRLF 后，内嵌 python heredoc 读文件行号与 diff 新增行号错位，AST 检测失灵；须确保脚本文件为 LF（UTF-8 无 BOM）再跑。
- **AI 不能代替人触发真实 CI**：原会话末尾 AI 坦承「无法直接连接 GitHub 仓库去触发真实的 Actions 运行」，所贴「试跑日志」与「模拟 Artifact 文件列表」全部是沙盒内逻辑推演的模拟产物（导出 txt L7456-L7521），不能作为门禁验证证据；首次 CI 运行必须由人开 PR 完成（对应 §7 首个未勾选项）。
- **DSH 设置选择（2026-12-29 核对源码）**：推理等级保持 `Default`（即 `Hy4.1 flash · 限时免费`），按会话级从下次请求生效，运行中步骤保留启动强度，换路由会让上游 KV Cache 失效；不开「智能体团队协作」——Team 只提供共享任务板与 4 个任务工具（每成员每请求固定 token 成本），不创建隔离工作区、不跨进程协调、`write_scopes` 仅提示不锁文件，与「终审靠独立新会话」冲突；用普通会话/子代理即可满足 AI1/AI2 分工。
- **PAT 推 CI 文件必须带 `workflow` scope**：GitHub 明确拒绝 PAT 创建/更新 `.github/workflows/*`（报错原文见 §7 认证演进），勾 `workflow` scope 或改用 SSH 均可解。
- **GitHub 443 修复链与噪音**：修复过程曾借助 hosts 映射 + FastGithub（后续 DSH「清理hosts中GitHub映射」会话已删除 hosts 备份、未动 FastGithub/DNS）；推送时的 `system-commandline-sentinel-files ... is denied` 是沙箱环境噪音，不阻断推送，勿据此误判失败。

---

## 9. 如何用这个文件恢复上下文

新会话第一句直接说：**「先读 multi-ai-gate 仓库根目录的 PROJECT.md，再继续」**。
若模型读不到仓库，把本文件原样粘贴进去即可。本文件已涵盖目标、架构、机制、版本演进、CI 配置、落地状态、进度与下一步。
