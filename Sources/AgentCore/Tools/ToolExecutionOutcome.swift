import Foundation

/// Result of executing a tool call through `ToolRegistry`.
public struct ToolExecutionOutcome: Sendable, Equatable {
  public let output: String
  public let isError: Bool

  public init(output: String, isError: Bool) {
    self.output = output
    self.isError = isError
  }
}
