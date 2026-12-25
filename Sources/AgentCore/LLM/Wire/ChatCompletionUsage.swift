import Foundation

struct ChatCompletionUsage: Decodable {
  let promptTokens: Int
  let completionTokens: Int

  enum CodingKeys: String, CodingKey {
    case promptTokens = "prompt_tokens"
    case completionTokens = "completion_tokens"
  }
}
