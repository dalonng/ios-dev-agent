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

  public static func sum(
    _ records: [UsageRecord],
    defaultModel: String = "unknown"
  ) -> UsageRecord {
    let model = records.last?.model ?? defaultModel
    let input = records.reduce(0) { $0 + $1.inputTokens }
    let output = records.reduce(0) { $0 + $1.outputTokens }
    let latency = records.reduce(0) { $0 + $1.latencyMs }
    let rawCost = records.reduce(0.0) { $0 + $1.estimatedCostUSD }
    let roundedCost = (rawCost * 1_000_000.0).rounded() / 1_000_000.0
    return UsageRecord(
      model: model,
      inputTokens: input,
      outputTokens: output,
      latencyMs: latency,
      estimatedCostUSD: roundedCost
    )
  }
}
