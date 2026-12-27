import Foundation

public struct ChatMessage: Codable, Sendable, Equatable {
  public let role: ChatRole
  public let content: String?
  public let toolCalls: [ToolCall]?
  public let toolCallId: String?
  public let name: String?

  public init(
    role: ChatRole,
    content: String? = nil,
    toolCalls: [ToolCall]? = nil,
    toolCallId: String? = nil,
    name: String? = nil
  ) {
    self.role = role
    self.content = content
    self.toolCalls = toolCalls
    self.toolCallId = toolCallId
    self.name = name
  }

  public static func system(_ content: String) -> ChatMessage {
    ChatMessage(role: .system, content: content)
  }

  public static func user(_ content: String) -> ChatMessage {
    ChatMessage(role: .user, content: content)
  }

  public static func assistant(
    _ content: String?,
    toolCalls: [ToolCall]? = nil
  ) -> ChatMessage {
    ChatMessage(role: .assistant, content: content, toolCalls: toolCalls)
  }

  public static func toolResult(
    toolCallId: String,
    name: String,
    content: String
  ) -> ChatMessage {
    ChatMessage(role: .tool, content: content, toolCallId: toolCallId, name: name)
  }

  enum CodingKeys: String, CodingKey {
    case role
    case content
    case toolCalls = "tool_calls"
    case toolCallId = "tool_call_id"
    case name
  }
}
