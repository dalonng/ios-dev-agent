# ios-dev-agent (Swift Edition)

一个面向 iOS 开发者的 **10 天手写 Agent 编排实战工程（Swift 原生版）**，与 Python 版 1:1 同步演进，方便对比两种生态在工程实现、并发编排与类型安全上的差异。

**核心原则**：零第三方框架依赖，纯 **Swift 6.4 + Foundation (`URLSession` / `Codable` / Swift Concurrency) + Swift Testing**，兼容 OpenAI、Gemini（OpenAI 兼容接口）、DeepSeek、OpenRouter、火山方舟等云端付费模型。

## 10 天实战进度

- [x] **Day 1**：SPM 工程初始化、`.env` 加载、零依赖 `LLMClient`、Token/耗时/费用统计、基于 `Codable` 的结构化输出、`justfile` + SwiftFormat + SwiftLint
- [x] **Day 2**：手写单 Agent ReAct + Tool Calling 闭环
- [ ] **Day 3**：接入 iOS 工具链（`git diff`、代码搜索、日志诊断与上下文截断）
- [ ] **Day 4**：工具权限分级与人工确认（Human-in-the-Loop）
- [ ] **Day 5**：意图路由（Routing）+ 串行流水线（Chaining）
- [ ] **Day 6**：并行编排（Swift `async let` / `TaskGroup` 三路并行代码审查）
- [ ] **Day 7**：反思自纠环（Evaluator-Optimizer：Swift 单测生成 → 评审 → 修正）
- [ ] **Day 8**：Planner + Worker 多步任务编排
- [ ] **Day 9**：长期规则记忆 + 编排链路 Tracing 成本面板
- [ ] **Day 10**：最小化回归评测与日常化收口

## 常用命令（通过 `justfile` 统一管理）

```bash
# 查看所有命令
just

# 配置 API Key（支持 OpenAI 与 Gemini 等兼容接口）
cp .env.example .env

# 检查配置 / 测试对话 / 测试结构化分诊 / 测试 ReAct Agent
just config
just ping "用一句话解释 Swift 的 actor 是干什么的"
just triage "首页 SwiftUI 列表滑动时偶发卡顿，且在异步刷新数据时控制台报主线程更新警告"
just agent "查看当前 Swift 工程目录并读取 Package.swift，总结模块划分"

# 代码格式化、静态检查、自动修复、跑单测、一键全量检查
just fmt
just lint
just fix
just test
just check
```
