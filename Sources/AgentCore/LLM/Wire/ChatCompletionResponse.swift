import Foundation

struct ChatCompletionResponse: Decodable {
  let model: String?
  let choices: [ChatCompletionChoice]
  let usage: ChatCompletionUsage?
}
