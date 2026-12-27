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

  static func makeChatResponseJSON(
    content: String,
    model: String = "gpt-4o-mini",
    promptTokens: Int = 1000,
    completionTokens: Int = 500
  ) throws -> String {
    let encodedContent = try #require(
      String(data: JSONEncoder().encode(content), encoding: .utf8)
    )
    return """
    {
      "model": "\(model)",
      "choices": [
        {
          "message": { "role": "assistant", "content": \(encodedContent) },
          "finish_reason": "stop"
        }
      ],
      "usage": {
        "prompt_tokens": \(promptTokens),
        "completion_tokens": \(completionTokens)
      }
    }
    """
  }

  static func makeToolCallResponseJSON(
    content: String? = nil,
    toolCalls: [ToolCall],
    model: String = "gpt-4o-mini",
    promptTokens: Int = 1000,
    completionTokens: Int = 200
  ) throws -> String {
    let encodedContent: String = if let content {
      try #require(
        String(data: JSONEncoder().encode(content), encoding: .utf8)
      )
    } else {
      "null"
    }
    let encodedCalls = try #require(
      String(data: JSONEncoder().encode(toolCalls), encoding: .utf8)
    )
    return """
    {
      "model": "\(model)",
      "choices": [
        {
          "message": {
            "role": "assistant",
            "content": \(encodedContent),
            "tool_calls": \(encodedCalls)
          },
          "finish_reason": "tool_calls"
        }
      ],
      "usage": {
        "prompt_tokens": \(promptTokens),
        "completion_tokens": \(completionTokens)
      }
    }
    """
  }
}
