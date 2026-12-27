# Day 2 笔记：手写单 Agent ReAct + Tool Calling 闭环

## 核心架构

Day 2 在零第三方依赖的前提下，把 Day 1 的单轮 `LLMClient` 升级为完整的 **ReAct（Thought → Action → Observation）工具调用闭环**：

1. **LLM Tool Calling 协议层 (`Sources/AgentCore/LLM/`)**
   - `ToolCalling/`：`JSONValue`（递归 `Sendable + Codable` 枚举，替代 Python 动态 `dict[str, Any]`）、`ToolDefinition` / `ToolFunctionDefinition`（请求参数 `tools` / `tool_choice`）、`ToolCall` / `ToolCallFunction`（解码 `tool_calls`）。
   - `Messages/`：`ChatMessage` 扩展支持 `tool_calls`（assistant 消息）与 `tool_call_id` + `name`（tool 消息）。
   - `StructuredOutput/` / `Transport/` / `Wire/`：结构化输出解析、HTTP 传输抽象与内部协议 DTO 分层隔离。
   - `UsageRecord.sum(_:)`：将多轮 ReAct 调用的 Token、延迟与估算费用汇总为一次运行的账单。

2. **工具抽象与工作区沙箱 (`Sources/AgentCore/Tools/`)**
   - 核心运行时（`Tools/`）：
     - `AgentTool` 协议（`Sendable`）：统一约束工具名称、描述、JSON Schema 与 `async throws` 执行入口。
     - `ToolRegistry`：按注册顺序稳定输出 `definitions`，并在执行阶段做**错误隔离**——未知工具、非法 JSON 参数、运行时异常都会转为可读的 `Error: ...` 文本回传给模型，让 Agent 能够自纠而不是直接崩溃。
     - `ToolError` / `ToolExecutionOutcome`：统一错误类型与执行结果模型。
   - 工作区内置工具（`Tools/Workspace/`）：
     - `WorkspacePathResolver`：规范化符号链接与路径，拦截任何企图逃逸出 `workspaceRoot`（如 `../../etc/passwd`）的路径访问。
     - 内置只读工具：`get_workspace_info`、`list_directory`、`read_file`（支持行号分段与字符截断防上下文爆炸），由 `ToolRegistry+Workspace.swift` 统一组装。

3. **ReAct 编排循环 (`Sources/AgentCore/Agent/`)**
   - `ReActAgent.run(task:onEvent:)`：
     - 维护完整 `messages` 轨迹，每轮调用 `LLMClient.chat(messages:tools:)`；
     - 若模型未请求工具（`toolCalls.isEmpty`），直接结束并返回 `.completed`；
     - 若模型请求一个或多个工具，逐一执行并按 `tool_call_id` 回填 `.tool` 观测消息；
     - 受 `maxSteps` 上限保护，防止死循环与费用失控（触发时返回 `.maxStepsReached`）；
     - 通过 `onEvent: (@Sendable (AgentEvent) -> Void)?` 实时透出 Thought / Action / Observation，CLI 可直接打印轨迹，单测也能断言完整事件流。

## Swift 版 vs Python 版对照（Day 2）

| 能力维度 | Python 版 (`iOSDevAgent`) | Swift 版 (`ios-dev-agent`) |
| :--- | :--- | :--- |
| 动态 JSON Schema / 参数 | `dict[str, Any]` + `json.loads` | 递归值类型 `JSONValue`（严格 `Sendable` + `Codable`） |
| 工具契约 | ABC / `Protocol` + Pydantic 参数模型 | `AgentTool: Sendable` 协议 + `ToolDefinition` |
| 工具错误自纠 | `try/except` 返回错误字符串给 `role: tool` | `ToolRegistry.execute` 返回 `ToolExecutionOutcome(output, isError)` |
| 路径安全边界 | `Path.resolve().is_relative_to(root)` | `WorkspacePathResolver`（`resolvingSymlinksInPath` + 边界前缀校验） |
| 实时轨迹观测 | 回调函数 / generator | `@Sendable (AgentEvent) -> Void` 事件回调 |
| 多轮单元测试 | Fake OpenAI client 队列响应 | `actor MockTransport` 队列响应 + Swift Testing |
