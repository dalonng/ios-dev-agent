import AgentCore
import Foundation
import Testing

@Suite("LLMClient Tests")
struct LLMClientTests {
  @Test
  func `chat returns content, tokens, and estimated USD cost`() async throws {
    let body = """
    {
      "model": "gpt-4o-mini",
      "choices": [
        {
          "message": { "role": "assistant", "content": "actor 保护可变状态避免数据竞争" },
          "finish_reason": "stop"
        }
      ],
      "usage": {
        "prompt_tokens": 2000,
        "completion_tokens": 1000
      }
    }
    """
    let transport = MockTransport(jsonString: body)
    let client = try LLMClient(settings: TestFixtures.makeSettings(), transport: transport)

    let result = try await client.chat(
      messages: [ChatMessage(role: .user, content: "解释 actor")]
    )

    #expect(result.content == "actor 保护可变状态避免数据竞争")
    #expect(result.usage.inputTokens == 2000)
    #expect(result.usage.outputTokens == 1000)
    #expect(result.usage.totalTokens == 3000)
    #expect(abs(result.usage.estimatedCostUSD - 0.0009) < 0.000001)
    #expect(result.finishReason == "stop")

    let request = try #require(await transport.lastRequest)
    #expect(request.url?.absoluteString == "https://api.openai.com/v1/chat/completions")
    #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer sk-test-1234567890")
  }

  @Test
  func `chatJSON decodes fenced JSON into TaskTriage`() async throws {
    let innerJSON = """
    ```json
    {
      "category": "performance",
      "summary": "SwiftUI 列表滑动卡顿且存在后台线程更新 UI",
      "suspected_areas": ["SwiftUI", "Swift Concurrency", "MainActor"],
      "suggested_next_steps": [
        "用 Instruments Time Profiler 定位主线程耗时",
        "为 ViewModel 标注 @MainActor"
      ],
      "complexity": "medium"
    }
    ```
    """
    let escaped = try String(
      data: JSONEncoder().encode(innerJSON),
      encoding: .utf8
    )
    let encodedContent = try #require(escaped)
    let body = """
    {
      "model": "gpt-4o-mini",
      "choices": [
        {
          "message": { "role": "assistant", "content": \(encodedContent) },
          "finish_reason": "stop"
        }
      ],
      "usage": {
        "prompt_tokens": 1000,
        "completion_tokens": 500
      }
    }
    """
    let transport = MockTransport(jsonString: body)
    let client = try LLMClient(settings: TestFixtures.makeSettings(), transport: transport)

    let (triage, usage) = try await client.chatJSON(
      messages: [ChatMessage(role: .user, content: "列表卡顿且有主线程警告")],
      as: TaskTriage.self
    )

    #expect(triage.category == .performance)
    #expect(triage.complexity == .medium)
    #expect(triage.suspectedAreas.contains("MainActor"))
    #expect(usage.totalTokens == 1500)
  }

  @Test
  func `chatJSON throws invalidStructuredOutput on schema mismatch`() async throws {
    let body = """
    {
      "model": "gpt-4o-mini",
      "choices": [
        {
          "message": { "role": "assistant", "content": "{\\"category\\":\\"invalid\\"}" },
          "finish_reason": "stop"
        }
      ],
      "usage": { "prompt_tokens": 100, "completion_tokens": 20 }
    }
    """
    let transport = MockTransport(jsonString: body)
    let client = try LLMClient(settings: TestFixtures.makeSettings(), transport: transport)

    await #expect(throws: LLMError.self) {
      _ = try await client.chatJSON(
        messages: [ChatMessage(role: .user, content: "test")],
        as: TaskTriage.self
      )
    }
  }
}
