import Foundation

public enum LLMError: Error, LocalizedError, Sendable {
  case httpError(statusCode: Int, body: String)
  case emptyChoices
  case invalidStructuredOutput(schemaName: String, rawContent: String, underlying: String)

  public var errorDescription: String? {
    switch self {
    case let .httpError(statusCode, body):
      "LLM API 请求失败 (HTTP \(statusCode)):\n\(body)"
    case .emptyChoices:
      "LLM API 返回的 choices 为空"
    case let .invalidStructuredOutput(schemaName, rawContent, underlying):
      """
      模型输出未能通过 \(schemaName) 校验。
      原始输出：\(rawContent)
      校验错误：\(underlying)
      """
    }
  }
}
