# GeminiCrew：面向 macOS Gemini.app 的三通道原生 MCP 与 CLI 调度器

**GeminiCrew**（Bundle ID：`io.github.harzva.geminicrew`）是一个仅运行于 **macOS 14.0+** 的原生 Swift 应用，将官方 `Gemini.app`（`com.google.GeminiMacOS`）封装为标准 stdio MCP Server（服务名 `gemini_crew`）、命令行工具、SQLite WAL 本地队列以及内嵌实时进度卡。项目源码已公开于 GitHub：[https://github.com/Harzva/gemini_crew](https://github.com/Harzva/gemini_crew)。

---

## 一、项目定位与上游开源归属

`GeminiCrew` 基于以下两个 MIT 许可的开源项目衍生构建，并完整保留原始版权声明与许可文本：

- **`ginhoor/gemini-worker-mcp`**（MIT License，原文保留于 `LICENSE`）：提供 Swift 核心、SQLite WAL 持久化队列、stdio MCP Server、CLI 入口与测试框架。
- **`vorojar/gemini-ax`**（MIT License，原文保留于 `App/LICENSE`）：提供 macOS Accessibility（`AXUIElement`）界面驱动基础原语与命令审批规则结构。

衍生归属说明记录于仓库根目录 `THIRD_PARTY_NOTICES.md`。`GeminiCrew` 在上游基础上新增了 `Your Gemini / 智能体` 常驻流通道（`App/YourGeminiAgent.swift`）、DevSpace 工作区透传（`gemini_chat`）、防递归环境变量护栏（`GEMINI_WORKER_SUBAGENT=1`）、遵循 `CREW-SPEC-v1` 的统一命令规范，以及 4 套可持久化切换的对话内嵌活进度卡。

> 注：运行时不依赖 Python 或 Node.js，默认仅监听本地 stdio，不开放网络端口。

---

## 二、三条执行通道与媒体工具

在共享的 SQLite WAL 本地队列之上，`GeminiCrew` 按任务类型划分出三条对称执行通道与两个媒体生成工具：

| 通道 / 工具 | 目标视图 | 适用范围 |
| :--- | :--- | :--- |
| `gemini_chat` | `Gemini.app` Chat | 快速对话与分析；`project` 位于 `~/.devspace/config.jsonc` 的 `allowedRoots` 内时，跳过 AX 文件夹切换，自动注入 DevSpace `open_workspace` 引导提示。 |
| `gemini_task` | `Gemini.app` Task | 原生本地文件夹关联与文件执行；覆盖 DevSpace 范围外目录，并支持交互式提问卡片响应（`answer_question`）。 |
| `gemini_agent` | `Your Gemini / 智能体`（`⇧⌘X`） | 进入常驻单流个人智能体视图，**不新建对话**，保留个人记忆、日程与邮件上下文；支持最多 5 个本地附件与可选 DevSpace 工作区。 |
| `generate_image` / `generate_video` | Chat / Omni 工具 | 生成本地 PNG 图片或 MP4/GIF 视频；通过 `result_by_id(image_mode="file"\|"preview"\|"inline"\|"none")` 读取元数据、预览块或原图。 |

### 1. `gemini_chat`：DevSpace 工作区直连

当 `gemini_chat` 接收 `--project` 参数且路径严格匹配 DevSpace `allowedRoots` 目录边界（按最长根前缀匹配，防止 `/Volumes/Workspace2` 误匹配 `/Volumes/Workspace`）时，调度器保持 `folder` 为空，改由提示词引导 `Gemini.app` 调用 `open_workspace` 访问目标仓库；位于 `allowedRoots` 之外的路径直接返回错误并提示改用 `gemini_task`。

![GeminiCrew Chat · DevSpace · carbon 执行中状态卡片（含进度环、三步阶段条、工作区与 2 个附件元数据）](./images/01-chat-devspace-running.png)

*图 1：`gemini_chat`（DevSpace · `carbon`）执行中状态，显示 `送达 Gemini → Gemini 生成中 → 结果就绪` 三步阶段条、`demo-app` 工作区、`2 个附件`与实时预览流。*

![GeminiCrew Chat · DevSpace · carbon 已完成状态卡片（100% 进度条、全绿完成标记与结果正文）](./images/02-chat-devspace-done.png)

*图 2：`gemini_chat`（DevSpace · `carbon`）已完成状态，进度条收束至 100%，展示结构化排查结论与原位复制按钮。*

### 2. `gemini_agent`：`Your Gemini / 智能体` 常驻流与多气泡合并

`Your Gemini / 智能体` 界面不存在常规 Chat 的模型/思考档位选择器与新建对话按钮。`App/YourGeminiAgent.swift` 使用实机探测的 AX 锚点定位与隔离回复：

- 侧栏入口匹配：`description == "智能体"` / `"agent"` 或 `help` 包含 `⇧⌘X` / `shift+cmd+x`。
- 页面就绪锚点：`your_gemini_current_task_pill_accessibility` 与 `your_gemini_presence_spark`。
- 气泡反应标记：`your_gemini_reply_reaction_thumbs_up` 与 `your_gemini_reply_reaction_thumbs_down`。
- 多气泡过滤与合并：排除 `答得好`、`答得不好`、`打开 Gemini 正在处理的内容。` 以及中英文相对/日期时间戳，通过尾前缀重叠算法隔离新气泡；文本稳定且出现反应按钮后等待 **`3.5s` 静默宽限窗**，再以 `\n\n` 合并连续回复气泡。

![GeminiCrew Agent · 常驻流 执行中状态卡片（送达智能体与智能体处理中阶段）](./images/03-agent-stream-running.png)

*图 3：`gemini_agent`（`Agent · 常驻流`）执行中状态，卡片标题切换为 `GeminiCrew`，阶段文案更新为 `送达智能体 → 智能体处理中`。*

![GeminiCrew Agent · 常驻流 已完成状态卡片（3.5s 静默窗口合并后的连续回复正文）](./images/04-agent-stream-done.png)

*图 4：`gemini_agent`（`Agent · 常驻流`）已完成状态，按 `3.5s` 静默窗口合并连续助手气泡后输出完整待办优先级结果。*

### 3. `gemini_task`：交互式提问挂起与续答

`gemini_task` 运行期间遇到 `Gemini.app` 弹出交互式确认卡片时，状态自动切为 `awaiting_question`（卡片显示琥珀色提醒条与 `待回复` 标记），调用方通过 `answer_question(job_id, choice=<1..N> | text=... | dismiss=true)` 续答，避免重复发起新任务。

![GeminiCrew Task · neon 待回复提问状态卡片（琥珀色感叹号环与交互确认提示条）](./images/05-task-awaiting-question.png)

*图 5：`gemini_task`（`neon`）遇到交互式提问卡片时切换为 `待回复` 状态，并在卡片内展示待确认问题摘要。*

---

## 三、17 工具 MCP 面与 4 套内嵌卡片皮肤

`gemini_crew` MCP Server 共暴露 **17 个工具**（16 个模型可调用工具 + 1 个应用内动作工具 `worker_ui_action`）以及 2 个 SEP-1865 MCP App 资源：

- **绑定内嵌活进度卡（`ui://gemini-worker/card.html`）的 7 个派单工具**：`submit`、`gemini_chat`、`gemini_task`、`gemini_agent`、`followup`、`generate_image`、`generate_video`。
- **绑定总控台面板（`ui://gemini-worker/panel.html`）的 3 个工具**：`health_check`（仅显式调用）、`list_jobs`、`usage_limits`。
- **纯结构化 JSON（无内嵌卡片）的 6 个工具**：`status`、`result_by_id`、`recover_answer`、`cancel_job`、`answer_question`、`clear_blocker`。

活进度卡采用冷灰蓝配色、透明 iframe 嵌入、零渐变与零嵌套边框设计，运行时每 `1.2s` 轮询 `worker_ui_action(action="job_status")`，终态立即停止。卡片支持 4 套皮肤并通过 `settings.json` 的 `card_skin` 字段持久化（由 `resources/read` 零闪烁注入）：

- `studio`（默认）：环形进度、顶部阶段条与三步节点（实测卡片高度 **`277px`**）。
- `kimi`：圆点状态指示与 `01 · 02 · 03` 编号排版（实测高度 **`263px`**）。
- `rail`：隐藏步骤与次要元信息的紧凑条状布局（实测高度 **`171px`**，较 `studio` 降低 **38%**）。
- `terminal`：等宽字体与 ASCII 状态前缀 `[✓]` / `[>]` / `[3]`（实测高度 **`276px`**）。

![GeminiCrew 四套内联卡片皮肤 2x2 对比图（Studio 经典、Kimi 极简、紧凑胶囊、极客终端）](./images/06-skins-comparison.png)

*图 6：同一 `Chat · DevSpace`（`carbon`）运行中任务在 4 套皮肤下的实际渲染高度与排版对比。*

---

## 四、安全约束与零 Token 异步回收

`GeminiCrew` 在本地调度器与 MCP 协议层落实以下硬性约束（详见仓库 `docs/CREW-SPEC-v1.md`）：

1. **禁止主动探测 `health_check`**：MCP `instructions` 明确约束模型仅在用户显式调用 `GeminiCrew` / `Gemini.app` 时才访问任何工具，不主动触发 `health_check`。
2. **防递归派单护栏（`GEMINI_WORKER_SUBAGENT=1`）**：当环境变量 `GEMINI_WORKER_SUBAGENT=1` 生效时（例如由 Gemini 拉起的子代理进程），所有派单入口（`plan`、`planImage`、`planVideo`、`followup`、`enqueue`）立即返回 `recursion_blocked`，仅放行只读查询。
3. **附件 fail-fast 校验**：单次最多附带 **5 个**本地绝对路径或 `~` 路径文件（`png` / `jpg` / `jpeg` / `webp` / `gif` / `pdf`，单文件 ≤ 25 MB）；拒绝符号链接、目录、空文件、不可读文件及敏感文件名（`.env`、`.ssh`、`credentials`、`keychain`、`cookie`、`.pem`、`.key`、`secret`、`token`、`.sqlite`、`.db`），失败时直接报错，不静默丢弃附件退回纯文本。
4. **未确认状态防重发**：提交点之后状态落为 `unconfirmed` 的任务禁止重发，仅允许调用只读 `recover_answer` 核对结果。
5. **零 Token 本地守望（`watch`）**：派单返回 `watch_command` 后，直接置于后台 shell 执行；`watch` 仅监听本地 SQLite WAL 队列变化，等待期间消耗 **0 次 AX 调用与 0 LLM Token**，遇到完成、提问卡片或 UI 阻塞立即退出并输出紧凑 JSON。

---

## 五、`/geminicrew` 统一指令规范（`CREW-SPEC-v1`）

`GeminiCrew` 与 `DotCrew` 共用 `CREW-SPEC-v1` 斜杠指令语法：

```text
/geminicrew [mode] [--project DIR] [--folder DIR] [--model M] [--thinking low|medium|high]
            [--attach FILE...] [--aspect-ratio W:H] [--output-dir DIR]
            [--skin studio|kimi|rail|terminal] [--timeout SEC] [--request-id ID] <prompt>
```

常用子命令包括：

- `agent` / `chat` / `task`：显式锁定三条执行通道。
- `image` / `video`：调用媒体生成工具。
- `panel` / `health`：打开总控台或执行显式健康检查。
- `skin <studio|kimi|rail|terminal>`：持久化卡片皮肤偏好。
- `watch [job_id...]` / `recover <job_id>` / `cancel <job_id>`：后台守望、只读补取与取消。

省略 `mode` 时，按参数与意图自动分流：传入 `--folder` 走 `gemini_task`；传入 DevSpace 覆盖的 `--project` 走 `gemini_chat`；涉及个人记忆/邮件/日程或常驻流走 `gemini_agent`；其余默认 `gemini_chat`。

---

## 六、安装与 MCP 接入配置

在 macOS 14+ 上安装 `GeminiCrew.app` 至 `/Applications/` 后，于 MCP 客户端配置中登记 stdio 服务（默认不覆盖现有 `gemini_worker` 配置）：

```json
{
  "mcpServers": {
    "gemini_crew": {
      "command": "/Applications/GeminiCrew.app/Contents/MacOS/GeminiWorker",
      "args": ["mcp"],
      "disabled": false
    }
  }
}
```

命令行自检与状态查看：

```sh
# 轻量自检（验证 17 工具与 2 资源注册）
"/Applications/GeminiCrew.app/Contents/MacOS/GeminiWorker" --check

# 显式健康检查（含 DevSpace allowedRoots 摘要）
"/Applications/GeminiCrew.app/Contents/MacOS/GeminiWorker" health

# 零 Token 守望单个或多个任务
"/Applications/GeminiCrew.app/Contents/MacOS/GeminiWorker" watch <JOB_ID_1> <JOB_ID_2>
```

首次启动时，需在 **系统设置 → 隐私与安全性 → 辅助功能** 为 `GeminiCrew.app` 授予一次权限；使用持久化 `Developer ID Application` 证书签名时，后续同 Bundle ID 升级可保留辅助功能授权。

---

## 七、已验证范围与已知边界

### 已验证项
- **单元测试**：`swift test` 共执行 **44/44 通过，0 失败**（覆盖 `YourGeminiAgent` 锚点与多气泡合并、`DevSpaceBridge` JSONC 与路径边界、`GEMINI_WORKER_SUBAGENT=1` 防递归、17 工具 MCP 契约与 `card.html` 皮肤持久化）。
- **构建与签名**：Universal 2（`x86_64` + `arm64`），`-warnings-as-errors` 编译通过，`codesign --verify --deep --strict` 校验有效，`--check` 自检通过。
- **界面审计与渲染检查**：导出的 `card.html` 通过 `ui-kb audit`（`1440×900`、`768×900`、`390×844` 均 0 硬失败 / 0 警告）；6 张 `GeminiCrew` 品牌截图均经实图核验，零水平溢出、零嵌套边框、零渐变。
- **MCP 冒烟检查**：通过真实 stdio 进程验证 `initialize` 与 `tools/list` 返回 17 个工具；CLI 验证 `GEMINI_WORKER_SUBAGENT=1 gemini-agent` 返回 `recursion_blocked`（退出码 `1`）。

### 已知边界
- 自动化验收未对正在使用的 `Gemini.app` 个人会话发起实机 AX 发送与多气泡端到端回合，以免干扰用户当前桌面上下文。
- 仅支持 macOS 14.0+ 与官方 `Gemini.app` 桌面端；窗口不可最小化、隐藏或切换为迷你悬浮框。
- 底层模型回复与生成媒体均视为不可信外部文本/文件，调用方需在执行高风险动作前自行核验。

---

## 仓库地址

- **GitHub**：[https://github.com/Harzva/gemini_crew](https://github.com/Harzva/gemini_crew)
- **协议规范**：`docs/CREW-SPEC-v1.md`
- **第三方声明**：`THIRD_PARTY_NOTICES.md`（MIT：`LICENSE`、`App/LICENSE`）
