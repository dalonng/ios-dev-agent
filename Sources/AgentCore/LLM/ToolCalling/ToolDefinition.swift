import Foundation

/// OpenAI-compatible tool declaration passed to `chat/completions`.
public struct ToolDefinition: Encodable, Sendable, Equatable {
  public let type: String
  public let function: ToolFunctionDefinition

  public init(type: String = "function", function: ToolFunctionDefinition) {
    self.type = type
    self.function = function
  }

  public init(name: String, description: String, parameters: JSONValue) {
    self.init(
      type: "function",
      function: ToolFunctionDefinition(
        name: name,
        description: description,
        parameters: parameters
      )
    )
  }
}
