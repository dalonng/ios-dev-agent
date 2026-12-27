import Foundation

/// Reason why a `ReActAgent` run terminated.
public enum AgentStopReason: String, Sendable, Equatable {
  case completed
  case maxStepsReached = "max_steps_reached"
}
