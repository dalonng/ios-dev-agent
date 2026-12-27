import Foundation

/// Function metadata and JSON Schema sent in the OpenAI `tools` request parameter.
public struct ToolFunctionDefinition: Encodable, Sendable, Equatable {
  public let name: String
  public let description: String
  public let parameters: JSONValue

  public init(name: String, description: String, parameters: JSONValue) {
    self.name = name
    self.description = description
    self.parameters = parameters
  }
}
