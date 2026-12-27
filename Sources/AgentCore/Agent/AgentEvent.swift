import Foundation

/// Real-time lifecycle events emitted during a `ReActAgent` run for CLI tracing or UI hooks.
public enum AgentEvent: Sendable, Equatable {
  case stepStarted(step: Int, maxSteps: Int)
  case modelResponded(step: Int, thought: String?, toolCalls: [ToolCall], usage: UsageRecord)
  case toolCompleted(step: Int, record: ToolExecutionRecord)
  case finished(stopReason: AgentStopReason)
}
