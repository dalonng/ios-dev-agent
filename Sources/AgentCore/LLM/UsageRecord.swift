import Foundation

public struct UsageRecord: Sendable, Equatable {
  public let model: String
  public let inputTokens: Int
  public let outputTokens: Int
  public let latencyMs: Int
  public let estimatedCostUSD: Double

  public var totalTokens: Int {
    inputTokens + outputTokens
  }

  public init(
    model: String,
    inputTokens: Int,
    outputTokens: Int,
    latencyMs: Int,
    estimatedCostUSD: Double
  ) {
    self.model = model
    self.inputTokens = inputTokens
    self.outputTokens = outputTokens
    self.latencyMs = latencyMs
    self.estimatedCostUSD = estimatedCostUSD
  }
}
