import AgentCore
import Foundation
import Testing

enum TestFixtures {
  static func makeSettings() throws -> Settings {
    let baseURL = try #require(URL(string: "https://api.openai.com/v1"))
    return Settings(
      apiKey: "sk-test-1234567890",
      baseURL: baseURL,
      model: "gpt-4o-mini",
      fastModel: "gpt-4o-mini",
      priceInputPer1M: 0.15,
      priceOutputPer1M: 0.60
    )
  }
}
