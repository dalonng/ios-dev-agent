import Foundation

/// Hand-crafted single-agent ReAct (Reason + Act) loop powered by OpenAI-compatible Tool Calling.
public struct ReActAgent: Sendable {
  public static let defaultSystemPrompt = """
  你是一位严谨的资深 iOS / Swift 研发助手，工作在 ReAct（Thought -> Action -> Observation）模式下。

  工作原则：
  1. 回答与本地工程相关的问题时，先调用工具核实真实文件与目录结构，不要凭空臆测。
  2. 每次只调用当前最必要的工具；拿到足够证据后立刻停止调用并给出清晰、有条理的最终回答。
  3. 如果工具返回错误（例如路径不存在或参数不合法），根据错误信息修正参数重试，或向用户如实说明。
  4. 在最终结论中明确引用你读取过的具体文件路径与关键发现。
  """

  public let client: LLMClient
  public let registry: ToolRegistry
  public let systemPrompt: String
  public let maxSteps: Int
  public let model: String?
  public let temperature: Double

  public init(
    client: LLMClient,
    registry: ToolRegistry,
    systemPrompt: String = ReActAgent.defaultSystemPrompt,
    maxSteps: Int = 8,
    model: String? = nil,
    temperature: Double = 0.2
  ) {
    self.client = client
    self.registry = registry
    self.systemPrompt = systemPrompt
    self.maxSteps = max(1, maxSteps)
    self.model = model
    self.temperature = temperature
  }

  public func run(task: String, onEvent: @Sendable (AgentEvent) -> Void) async throws -> AgentRunResult {
    var messages: [ChatMessage] = [.system(systemPrompt), .user(task)]
    let toolDefinitions = registry.definitions
    var steps: [AgentStep] = []
    var usageRecords: [UsageRecord] = []
    let fallbackModel = model ?? client.settings.model

    for stepNumber in 1 ... maxSteps {
      let outcome = try await executeStep(
        stepNumber: stepNumber,
        toolDefinitions: toolDefinitions,
        messages: &messages,
        onEvent: onEvent
      )
      steps.append(outcome.step)
      usageRecords.append(outcome.step.usage)

      if let finalAnswer = outcome.finalAnswer {
        onEvent(.finished(stopReason: .completed))
        return AgentRunResult(
          answer: finalAnswer,
          steps: steps,
          stopReason: .completed,
          messages: messages,
          totalUsage: UsageRecord.sum(usageRecords, defaultModel: fallbackModel)
        )
      }
    }

    onEvent(.finished(stopReason: .maxStepsReached))
    let fallbackAnswer = "已达到最大推理步数上限（\(maxSteps) 步），Agent 停止执行。可尝试调大 --max-steps 或缩小任务范围。"
    return AgentRunResult(
      answer: fallbackAnswer,
      steps: steps,
      stopReason: .maxStepsReached,
      messages: messages,
      totalUsage: UsageRecord.sum(usageRecords, defaultModel: fallbackModel)
    )
  }

  private func executeStep(
    stepNumber: Int,
    toolDefinitions: [ToolDefinition],
    messages: inout [ChatMessage],
    onEvent: @Sendable (AgentEvent) -> Void
  ) async throws -> (step: AgentStep, finalAnswer: String?) {
    onEvent(.stepStarted(step: stepNumber, maxSteps: maxSteps))
    let result = try await client.chat(
      messages: messages,
      model: model,
      temperature: temperature,
      tools: toolDefinitions.isEmpty ? nil : toolDefinitions
    )

    let trimmed = result.content.trimmingCharacters(in: .whitespacesAndNewlines)
    let thought: String? = trimmed.isEmpty ? nil : trimmed
    onEvent(
      .modelResponded(
        step: stepNumber,
        thought: thought,
        toolCalls: result.toolCalls,
        usage: result.usage
      )
    )

    if !result.hasToolCalls {
      messages.append(.assistant(result.content))
      let step = AgentStep(
        stepNumber: stepNumber,
        thought: thought,
        toolExecutions: [],
        usage: result.usage
      )
      return (step, result.content)
    }

    messages.append(.assistant(thought, toolCalls: result.toolCalls))
    let executions = await executeToolCalls(
      result.toolCalls,
      stepNumber: stepNumber,
      messages: &messages,
      onEvent: onEvent
    )
    let step = AgentStep(
      stepNumber: stepNumber,
      thought: thought,
      toolExecutions: executions,
      usage: result.usage
    )
    return (step, nil)
  }

  private func executeToolCalls(
    _ toolCalls: [ToolCall],
    stepNumber: Int,
    messages: inout [ChatMessage],
    onEvent: @Sendable (AgentEvent) -> Void
  ) async -> [ToolExecutionRecord] {
    var records: [ToolExecutionRecord] = []
    for call in toolCalls {
      let start = ContinuousClock.now
      let outcome = await registry.execute(
        name: call.function.name,
        rawArguments: call.function.arguments
      )
      let elapsed = start.duration(to: .now)
      let durationMs = Int(elapsed.components.seconds * 1000)
        + Int(elapsed.components.attoseconds / 1_000_000_000_000_000)

      let record = ToolExecutionRecord(
        callId: call.id,
        toolName: call.function.name,
        argumentsJSON: call.function.arguments,
        output: outcome.output,
        isError: outcome.isError,
        durationMs: durationMs
      )
      records.append(record)
      onEvent(.toolCompleted(step: stepNumber, record: record))
      messages.append(
        .toolResult(toolCallId: call.id, name: call.function.name, content: outcome.output)
      )
    }
    return records
  }
}
