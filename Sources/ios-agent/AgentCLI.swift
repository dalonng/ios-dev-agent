import AgentCore
import Foundation

@main
struct AgentCLI {
  static func main() async {
    let args = Array(CommandLine.arguments.dropFirst())
    do {
      let exitCode = try await run(args: args)
      if exitCode != 0 {
        exit(exitCode)
      }
    } catch {
      fputs("Error: \(error.localizedDescription)\n", stderr)
      exit(1)
    }
  }

  private static func run(args: [String]) async throws -> Int32 {
    guard let command = args.first else {
      printUsage()
      return 1
    }
    let rest = Array(args.dropFirst())

    switch command {
    case "-h", "--help", "help":
      printUsage()
      return 0
    case "check-config":
      try runCheckConfig()
      return 0
    case "ping":
      let (prompt, model) = try parseSingleArgAndModel(
        rest,
        usage: "ios-agent ping <prompt> [--model <name>]"
      )
      try await runPing(prompt: prompt, model: model)
      return 0
    case "analyze-task":
      let (description, model) = try parseSingleArgAndModel(
        rest,
        usage: "ios-agent analyze-task <description> [--model <name>]"
      )
      try await runAnalyzeTask(description: description, model: model)
      return 0
    case "agent":
      let options = try AgentCommandOptions.parse(rest)
      try await runAgent(options: options)
      return 0
    default:
      fputs("未知命令: \(command)\n\n", stderr)
      printUsage()
      return 1
    }
  }

  private static func parseSingleArgAndModel(
    _ args: [String],
    usage: String
  ) throws -> (String, String?) {
    var positional: [String] = []
    var model: String?
    var index = 0
    while index < args.count {
      if args[index] == "--model", index + 1 < args.count {
        model = args[index + 1]
        index += 2
      } else {
        positional.append(args[index])
        index += 1
      }
    }
    guard !positional.isEmpty else {
      throw CLIError.invalidArguments("用法: \(usage)")
    }
    return (positional.joined(separator: " "), model)
  }

  private static func runCheckConfig() throws {
    let settings = try Settings.load(requireAPIKey: false)
    let keyDisplay = settings.apiKey.isEmpty ? "未配置" : settings.maskedAPIKey
    print("""
    === iOSDevAgent Configuration (Swift) ===
    OPENAI_API_KEY     : \(keyDisplay)
    OPENAI_BASE_URL    : \(settings.baseURL.absoluteString)
    OPENAI_MODEL       : \(settings.model)
    OPENAI_FAST_MODEL  : \(settings.fastModel)
    Price Est. (per 1M): in=$\(settings.priceInputPer1M) / out=$\(settings.priceOutputPer1M)
    """)
  }

  private static func runPing(prompt: String, model: String?) async throws {
    let settings = try Settings.load(requireAPIKey: true)
    let client = LLMClient(settings: settings)
    let result = try await client.chat(
      messages: [
        ChatMessage(
          role: .system,
          content: "你是一位经验丰富的资深 iOS 工程师，回答简洁、准确、切中要点。"
        ),
        ChatMessage(role: .user, content: prompt),
      ],
      model: model
    )
    print("=== LLM Reply ===")
    print(result.content)
    printUsageRecord(result.usage)
  }

  private static func runAnalyzeTask(description: String, model: String?) async throws {
    let settings = try Settings.load(requireAPIKey: true)
    let client = LLMClient(settings: settings)
    let (triage, usage) = try await client.chatJSON(
      messages: [
        ChatMessage(
          role: .system,
          content: "你是 iOS 研发分诊助手，把开发需求或报错拆解为结构化 JSON。"
        ),
        ChatMessage(role: .user, content: description),
      ],
      as: TaskTriage.self,
      model: model
    )

    print("=== Structured Output (TaskTriage) ===")
    print("类别      : \(triage.category.rawValue) | 复杂度: \(triage.complexity.rawValue)")
    print("摘要      : \(triage.summary)")
    print("涉及领域  : \(triage.suspectedAreas.joined(separator: ", "))")
    print("建议下一步:")
    for (idx, step) in triage.suggestedNextSteps.enumerated() {
      print("  \(idx + 1). \(step)")
    }
    printUsageRecord(usage)
  }

  private static func runAgent(options: AgentCommandOptions) async throws {
    let settings = try Settings.load(requireAPIKey: true)
    let client = LLMClient(settings: settings)
    let workspaceURL = URL(fileURLWithPath: options.workspacePath)
    let registry = ToolRegistry.makeDefaultWorkspaceRegistry(workspaceRoot: workspaceURL)
    let agent = ReActAgent(
      client: client,
      registry: registry,
      maxSteps: options.maxSteps,
      model: options.model
    )

    if !options.quiet {
      print("=== ReAct Agent ===")
      print("Workspace: \(workspaceURL.standardizedFileURL.path)")
      print("Tools    : \(registry.names.joined(separator: ", "))")
      print("Max Steps: \(options.maxSteps)\n")
    }

    let quiet = options.quiet
    let result = try await agent.run(task: options.task) { event in
      guard !quiet else { return }
      renderAgentEvent(event)
    }

    print("\n=== Final Answer ===")
    print(result.answer)
    printAgentSummary(result)
  }

  private static func renderAgentEvent(_ event: AgentEvent) {
    switch event {
    case let .stepStarted(step, maxSteps):
      print("[Step \(step)/\(maxSteps)] Reasoning...")
    case let .modelResponded(_, thought, toolCalls, usage):
      if let thought, !toolCalls.isEmpty {
        print("  Thought : \(previewText(thought, limit: 200))")
      }
      if !toolCalls.isEmpty {
        for call in toolCalls {
          print("  Action  : \(call.function.name)(\(call.function.arguments))")
        }
      } else {
        print("  Status  : 生成最终回答 (\(usage.latencyMs) ms)")
      }
    case let .toolCompleted(_, record):
      let tag = record.isError ? "ERR" : "OK"
      let preview = previewText(record.output, limit: 160)
      print("  Observ. : [\(tag), \(record.durationMs) ms] \(preview)")
    case let .finished(stopReason):
      if stopReason == .maxStepsReached {
        print("  Warning : 达到最大步数上限，提前结束循环。")
      }
    }
  }

  private static func previewText(_ text: String, limit: Int) -> String {
    let singleLine = text
      .replacingOccurrences(of: "\n", with: " ↵ ")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    guard singleLine.count > limit else { return singleLine }
    return String(singleLine.prefix(limit)) + "..."
  }

  private static func printAgentSummary(_ result: AgentRunResult) {
    let usage = result.totalUsage
    let cost = String(format: "$%.6f", usage.estimatedCostUSD)
    print("""

    --- Agent Summary ---
    Stop Reason: \(result.stopReason.rawValue) | Steps: \(result.steps.count) | Tool Calls: \(result.toolCallCount)
    Model: \(usage.model) | In: \(usage.inputTokens) | Out: \(usage.outputTokens) | Total: \(usage.totalTokens) | Latency: \(usage.latencyMs) ms | Est. Cost: \(cost)
    """)
  }

  private static func printUsageRecord(_ usage: UsageRecord) {
    let cost = String(format: "$%.6f", usage.estimatedCostUSD)
    print("""

    --- Usage ---
    Model: \(usage.model) | In: \(usage.inputTokens) | Out: \(usage.outputTokens) | Total: \(usage.totalTokens) | Latency: \(usage.latencyMs) ms | Est. Cost: \(cost)
    """)
  }

  private static func printUsage() {
    print("""
    ios-agent (Swift Edition) — 从零手写 Agent 编排实战 CLI（Day 1-2）

    可用命令:
      check-config                       检查本地 .env 配置（不泄露明文 Key）
      ping <prompt> [--model <name>]     单次模型对话 + Token/耗时/费用观测
      analyze-task <desc> [--model ...]  结构化 JSON 输出演示：分诊一条 iOS 开发任务
      agent <task> [--workspace <dir>]   Day 2：单 Agent ReAct + Tool Calling 闭环
                   [--max-steps <n>] [--model <name>] [--quiet]
    """)
  }
}
