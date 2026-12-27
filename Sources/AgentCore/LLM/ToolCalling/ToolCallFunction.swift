import Foundation

/// Function invocation details returned inside an assistant's `tool_calls` array.
public struct ToolCallFunction: Codable, Sendable, Equatable {
  public let name: String
  public let arguments: String

  public init(name: String, arguments: String) {
    self.name = name
    self.arguments = arguments
  }
}
