import Foundation

struct ChatCompletionChoice: Decodable {
  let message: ChatCompletionMessage
  let finishReason: String?

  enum CodingKeys: String, CodingKey {
    case message
    case finishReason = "finish_reason"
  }
}
