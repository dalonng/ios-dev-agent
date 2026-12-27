import Foundation

/// Contract for a tool that a ReAct agent can invoke via LLM tool calling.
public protocol AgentTool: Sendable {
  var name: String { get }
  var description: String { get }
  var parametersSchema: JSONValue { get }

  func execute(arguments: [String: JSONValue]) async throws -> String
}

public extension AgentTool {
  var definition: ToolDefinition {
    ToolDefinition(name: name, description: description, parameters: parametersSchema)
  }
}
