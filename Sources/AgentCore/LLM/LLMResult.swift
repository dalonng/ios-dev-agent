import Foundation

public struct LLMResult: Sendable, Equatable {
  public let content: String
  public let toolCalls: [ToolCall]
  public let usage: UsageRecord
  public let finishReason: String?

  public var hasToolCalls: Bool {
    !toolCalls.isEmpty
  }

  public init(
    content: String,
    toolCalls: [ToolCall] = [],
    usage: UsageRecord,
    finishReason: String? = nil
  ) {
    self.content = content
    self.toolCalls = toolCalls
    self.usage = usage
    self.finishReason = finishReason
  }
}
