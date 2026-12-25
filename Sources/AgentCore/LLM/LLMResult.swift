import Foundation

public struct LLMResult: Sendable, Equatable {
  public let content: String
  public let usage: UsageRecord
  public let finishReason: String?

  public init(content: String, usage: UsageRecord, finishReason: String? = nil) {
    self.content = content
    self.usage = usage
    self.finishReason = finishReason
  }
}
