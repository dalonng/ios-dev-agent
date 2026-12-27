import Foundation

/// Single tool invocation and observation recorded within a ReAct step.
public struct ToolExecutionRecord: Sendable, Equatable {
  public let callId: String
  public let toolName: String
  public let argumentsJSON: String
  public let output: String
  public let isError: Bool
  public let durationMs: Int

  public init(
    callId: String,
    toolName: String,
    argumentsJSON: String,
    output: String,
    isError: Bool,
    durationMs: Int
  ) {
    self.callId = callId
    self.toolName = toolName
    self.argumentsJSON = argumentsJSON
    self.output = output
    self.isError = isError
    self.durationMs = durationMs
  }
}
