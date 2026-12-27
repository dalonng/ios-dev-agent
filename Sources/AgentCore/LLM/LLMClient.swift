import Foundation

/// Zero-dependency OpenAI-compatible Chat Completions client (works with OpenAI, Gemini, DeepSeek,
/// etc.).
public struct LLMClient: Sendable {
  public let settings: Settings
  private let transport: HTTPTransport

  public init(settings: Settings, transport: HTTPTransport = URLSessionTransport()) {
    self.settings = settings
    self.transport = transport
  }

  public func chat(
    messages: [ChatMessage],
    model: String? = nil,
    temperature: Double = 0.2,
    jsonObjectMode: Bool = false,
    tools: [ToolDefinition]? = nil,
    toolChoice: String? = nil
  ) async throws -> LLMResult {
    let targetModel = model ?? settings.model
    let endpoint = settings.baseURL.appendingPathComponent("chat/completions")

    var request = URLRequest(url: endpoint)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue("Bearer \(settings.apiKey)", forHTTPHeaderField: "Authorization")

    let effectiveTools = (tools?.isEmpty == false) ? tools : nil
    let effectiveToolChoice = effectiveTools != nil ? (toolChoice ?? "auto") : nil

    let payload = ChatCompletionRequest(
      model: targetModel,
      messages: messages,
      temperature: temperature,
      responseFormat: jsonObjectMode ? .jsonObject : nil,
      tools: effectiveTools,
      toolChoice: effectiveToolChoice
    )
    request.httpBody = try JSONEncoder().encode(payload)

    let start = ContinuousClock.now
    let (data, response) = try await transport.send(request)
    let elapsed = start.duration(to: .now)
    let latencyMs = Int(elapsed.components.seconds * 1000)
      + Int(elapsed.components.attoseconds / 1_000_000_000_000_000)

    guard (200 ..< 300).contains(response.statusCode) else {
      let body = String(data: data, encoding: .utf8) ?? "<binary>"
      throw LLMError.httpError(statusCode: response.statusCode, body: body)
    }

    let decoded = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
    guard let choice = decoded.choices.first else {
      throw LLMError.emptyChoices
    }

    let inputTokens = decoded.usage?.promptTokens ?? 0
    let outputTokens = decoded.usage?.completionTokens ?? 0
    let usage = UsageRecord(
      model: decoded.model ?? targetModel,
      inputTokens: inputTokens,
      outputTokens: outputTokens,
      latencyMs: latencyMs,
      estimatedCostUSD: estimateCost(inputTokens: inputTokens, outputTokens: outputTokens)
    )

    return LLMResult(
      content: choice.message.content ?? "",
      toolCalls: choice.message.toolCalls ?? [],
      usage: usage,
      finishReason: choice.finishReason
    )
  }

  public func chatJSON<Schema: StructuredOutputSchema>(
    messages: [ChatMessage],
    as schema: Schema.Type,
    model: String? = nil,
    temperature: Double = 0.0
  ) async throws -> (Schema, UsageRecord) {
    let schemaInstruction = """
    你必须且只能输出一个合法的 JSON 对象（不要输出任何额外说明或 Markdown 文本），并严格遵循以下结构定义：
    \(Schema.jsonSchemaDescription)
    """
    let augmented = [ChatMessage(role: .system, content: schemaInstruction)] + messages
    let result = try await chat(
      messages: augmented,
      model: model,
      temperature: temperature,
      jsonObjectMode: true
    )

    let rawJSON = JSONFenceStripper.strip(result.content)
    guard let jsonData = rawJSON.data(using: .utf8) else {
      throw LLMError.invalidStructuredOutput(
        schemaName: String(describing: schema),
        rawContent: result.content,
        underlying: "UTF-8 编码失败"
      )
    }

    do {
      let parsed = try JSONDecoder().decode(Schema.self, from: jsonData)
      return (parsed, result.usage)
    } catch {
      throw LLMError.invalidStructuredOutput(
        schemaName: String(describing: schema),
        rawContent: result.content,
        underlying: String(describing: error)
      )
    }
  }

  private func estimateCost(inputTokens: Int, outputTokens: Int) -> Double {
    let inCost = (Double(inputTokens) / 1_000_000.0) * settings.priceInputPer1M
    let outCost = (Double(outputTokens) / 1_000_000.0) * settings.priceOutputPer1M
    return ((inCost + outCost) * 1_000_000.0).rounded() / 1_000_000.0
  }
}
