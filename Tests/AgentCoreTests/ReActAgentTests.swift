import AgentCore
import Foundation
import os
import Testing

@Suite("ReActAgent Tests")
struct ReActAgentTests {
  private func makeTempWorkspace() throws -> URL {
    let root = FileManager.default.temporaryDirectory
      .appendingPathComponent("ios-dev-agent-react-\(UUID().uuidString)", isDirectory: true)
    let fm = FileManager.default
    try fm.createDirectory(at: root, withIntermediateDirectories: true)
    try "name: DemoApp\nplatform: macOS 14\n"
      .write(to: root.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)
    try "# DemoApp\nDay 2 ReAct Demo\n"
      .write(to: root.appendingPathComponent("README.md"), atomically: true, encoding: .utf8)
    return root
  }

  @Test
  func `completes directly in one step when model issues no tool calls`() async throws {
    let body = try TestFixtures.makeChatResponseJSON(
      content: "Swift actor 用于隔离可变状态，防止数据竞争。",
      promptTokens: 300,
      completionTokens: 50
    )
    let transport = MockTransport(jsonString: body)
    let client = try LLMClient(settings: TestFixtures.makeSettings(), transport: transport)
    let agent = ReActAgent(client: client, registry: ToolRegistry())

    let result = try await agent.run(task: "解释 actor")

    #expect(result.stopReason == .completed)
    #expect(result.answer == "Swift actor 用于隔离可变状态，防止数据竞争。")
    #expect(result.steps.count == 1)
    #expect(result.toolCallCount == 0)
    #expect(result.totalUsage.totalTokens == 350)
  }

  private func makeThreeTurnResponses() throws -> [String] {
    let turn1 = try TestFixtures.makeToolCallResponseJSON(
      content: "先查看目录结构。",
      toolCalls: [
        ToolCall(
          id: "call_1",
          function: ToolCallFunction(name: "list_directory", arguments: "{\"path\":\".\"}")
        ),
      ],
      promptTokens: 400,
      completionTokens: 60
    )
    let turn2 = try TestFixtures.makeToolCallResponseJSON(
      content: "读取 Package.swift 核实名称。",
      toolCalls: [
        ToolCall(
          id: "call_2",
          function: ToolCallFunction(name: "read_file", arguments: "{\"path\":\"Package.swift\"}")
        ),
      ],
      promptTokens: 600,
      completionTokens: 70
    )
    let turn3 = try TestFixtures.makeChatResponseJSON(
      content: "该工程为 DemoApp，目标平台为 macOS 14（来自 Package.swift）。",
      promptTokens: 800,
      completionTokens: 100
    )
    return [turn1, turn2, turn3]
  }

  @Test
  func `runs multi-turn ReAct loop with real workspace tools and aggregates usage`() async throws {
    let root = try makeTempWorkspace()
    defer { try? FileManager.default.removeItem(at: root) }

    let transport = try MockTransport(jsonStrings: makeThreeTurnResponses())
    let client = try LLMClient(settings: TestFixtures.makeSettings(), transport: transport)
    let registry = ToolRegistry.makeDefaultWorkspaceRegistry(workspaceRoot: root)
    let agent = ReActAgent(client: client, registry: registry, maxSteps: 6)

    let eventBuffer = OSAllocatedUnfairLock<[AgentEvent]>(initialState: [])
    let result = try await agent.run(task: "查看工程名与平台") { event in
      eventBuffer.withLock { $0.append(event) }
    }

    #expect(result.stopReason == .completed)
    #expect(result.steps.count == 3)
    #expect(result.toolCallCount == 2)
    #expect(result.answer.contains("DemoApp"))
    #expect(result.totalUsage.inputTokens == 1800)
    #expect(result.totalUsage.outputTokens == 230)
    #expect(result.totalUsage.totalTokens == 2030)

    let toolMessages = result.messages.filter { $0.role == .tool }
    #expect(toolMessages.count == 2)
    #expect(toolMessages[0].toolCallId == "call_1")
    #expect(toolMessages[0].content?.contains("Package.swift") == true)
    #expect(toolMessages[1].toolCallId == "call_2")
    #expect(toolMessages[1].content?.contains("DemoApp") == true)

    let events = eventBuffer.withLock { $0 }
    #expect(events.first == .stepStarted(step: 1, maxSteps: 6))
    #expect(events.last == .finished(stopReason: .completed))
  }

  @Test
  func `executes multiple tool calls in a single turn and recovers from tool errors`() async throws {
    let root = try makeTempWorkspace()
    defer { try? FileManager.default.removeItem(at: root) }

    let turn1 = try TestFixtures.makeToolCallResponseJSON(
      toolCalls: [
        ToolCall(
          id: "call_missing",
          function: ToolCallFunction(name: "read_file", arguments: "{\"path\":\"Missing.swift\"}")
        ),
        ToolCall(
          id: "call_readme",
          function: ToolCallFunction(name: "read_file", arguments: "{\"path\":\"README.md\"}")
        ),
      ]
    )
    let turn2 = try TestFixtures.makeChatResponseJSON(
      content: "Missing.swift 不存在，已从 README.md 确认这是 Day 2 ReAct Demo。"
    )

    let transport = MockTransport(jsonStrings: [turn1, turn2])
    let client = try LLMClient(settings: TestFixtures.makeSettings(), transport: transport)
    let registry = ToolRegistry.makeDefaultWorkspaceRegistry(workspaceRoot: root)
    let agent = ReActAgent(client: client, registry: registry)

    let result = try await agent.run(task: "检查 Missing.swift 和 README.md")

    #expect(result.stopReason == .completed)
    #expect(result.steps.count == 2)
    #expect(result.steps[0].toolExecutions.count == 2)
    #expect(result.steps[0].toolExecutions[0].isError == true)
    #expect(result.steps[0].toolExecutions[1].isError == false)
    #expect(result.answer.contains("Day 2 ReAct Demo"))
  }

  @Test
  func `stops cleanly when maxSteps guardrail is reached`() async throws {
    let root = try makeTempWorkspace()
    defer { try? FileManager.default.removeItem(at: root) }

    let loopTurn1 = try TestFixtures.makeToolCallResponseJSON(
      toolCalls: [
        ToolCall(
          id: "call_loop_1",
          function: ToolCallFunction(name: "get_workspace_info", arguments: "{}")
        ),
      ]
    )
    let loopTurn2 = try TestFixtures.makeToolCallResponseJSON(
      toolCalls: [
        ToolCall(
          id: "call_loop_2",
          function: ToolCallFunction(name: "get_workspace_info", arguments: "{}")
        ),
      ]
    )

    let transport = MockTransport(jsonStrings: [loopTurn1, loopTurn2])
    let client = try LLMClient(settings: TestFixtures.makeSettings(), transport: transport)
    let registry = ToolRegistry.makeDefaultWorkspaceRegistry(workspaceRoot: root)
    let agent = ReActAgent(client: client, registry: registry, maxSteps: 2)

    let result = try await agent.run(task: "不断查询工作区信息")

    #expect(result.stopReason == .maxStepsReached)
    #expect(result.steps.count == 2)
    #expect(result.toolCallCount == 2)
    #expect(result.answer.contains("最大推理步数上限"))
  }
}
