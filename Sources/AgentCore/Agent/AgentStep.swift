import Foundation

/// One Thought -> Action(s) -> Observation(s) turn of a `ReActAgent` run.
public struct AgentStep: Sendable, Equatable {
  public let stepNumber: Int
  public let thought: String?
  public let toolExecutions: [ToolExecutionRecord]
  public let usage: UsageRecord

  public init(
    stepNumber: Int,
    thought: String?,
    toolExecutions: [ToolExecutionRecord],
    usage: UsageRecord
  ) {
    self.stepNumber = stepNumber
    self.thought = thought
    self.toolExecutions = toolExecutions
    self.usage = usage
  }
}
