import Foundation

/// OpenAI-compatible tool call requested by the assistant.
public struct ToolCall: Codable, Sendable, Equatable {
  public let id: String
  public let type: String
  public let function: ToolCallFunction

  public init(id: String, type: String = "function", function: ToolCallFunction) {
    self.id = id
    self.type = type
    self.function = function
  }
}
