import Foundation

struct ChatCompletionRequest: Encodable {
  let model: String
  let messages: [ChatMessage]
  let temperature: Double
  let responseFormat: ResponseFormat?

  enum CodingKeys: String, CodingKey {
    case model
    case messages
    case temperature
    case responseFormat = "response_format"
  }
}
