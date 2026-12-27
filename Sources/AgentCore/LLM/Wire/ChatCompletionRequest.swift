import Foundation

struct ChatCompletionRequest: Encodable {
  let model: String
  let messages: [ChatMessage]
  let temperature: Double
  let responseFormat: ResponseFormat?
  let tools: [ToolDefinition]?
  let toolChoice: String?

  enum CodingKeys: String, CodingKey {
    case model
    case messages
    case temperature
    case responseFormat = "response_format"
    case tools
    case toolChoice = "tool_choice"
  }
}
