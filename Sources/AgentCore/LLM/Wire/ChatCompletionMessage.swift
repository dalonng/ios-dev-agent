import Foundation

struct ChatCompletionMessage: Decodable {
  let content: String?
  let toolCalls: [ToolCall]?

  enum CodingKeys: String, CodingKey {
    case content
    case toolCalls = "tool_calls"
  }
}
