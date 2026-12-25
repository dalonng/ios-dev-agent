# Day 1 笔记（Swift 版 vs Python 版对照）

| 能力维度 | Python 版 (`iOSDevAgent`) | Swift 版 (`ios-dev-agent`) |
| :--- | :--- | :--- |
| 依赖管理 | `pyproject.toml` + `.venv` | `Package.swift`（**零第三方依赖**） |
| LLM 通信层 | 官方 `openai` Python SDK | 原生 `URLSession` + `HTTPTransport` 协议（直接看清 HTTP JSON 协议） |
| 结构化输出校验 | `Pydantic BaseModel` | `Codable` + `StructuredOutputSchema` 协议 |
| 并发与异步 | `asyncio`（Day 6 用 `asyncio.gather`） | Swift Concurrency `async/await`（Day 6 用 `TaskGroup`） |
| 单元测试 | `pytest` + Fake SDK | Swift Testing (`@Suite` / `@Test` / `#expect` / 参数化测试) |
| 代码规范工具 | `Ruff`（Lint + Format） | `SwiftLint` + `SwiftFormat` |
| 命令入口 | `justfile`（完全一致的命令名） | `justfile`（完全一致的命令名） |
