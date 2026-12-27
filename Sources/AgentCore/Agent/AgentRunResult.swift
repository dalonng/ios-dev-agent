import Foundation

/// Final outcome, full step trajectory, message transcript, and aggregated usage of a ReAct run.
public struct AgentRunResult: Sendable, Equatable {
  public let answer: String
  public let steps: [AgentStep]
  public let stopReason: AgentStopReason
  public let messages: [ChatMessage]
  public let totalUsage: UsageRecord

  public var toolCallCount: Int {
    steps.reduce(0) { $0 + $1.toolExecutions.count }
  }

  public init(
    answer: String,
    steps: [AgentStep],
    stopReason: AgentStopReason,
    messages: [ChatMessage],
    totalUsage: UsageRecord
  ) {
    self.answer = answer
    self.steps = steps
    self.stopReason = stopReason
    self.messages = messages
    self.totalUsage = totalUsage
  }
}
