import Foundation

public enum ConfigError: Error, LocalizedError, Equatable, Sendable {
  case missingAPIKey
  case invalidBaseURL(String)
  case invalidNumber(name: String, raw: String)

  public var errorDescription: String? {
    switch self {
    case .missingAPIKey:
      """
      未检测到有效的 OPENAI_API_KEY。
      请先执行: cp .env.example .env，然后在 .env 中填入你的真实 API Key。
      """
    case let .invalidBaseURL(raw):
      "环境变量 OPENAI_BASE_URL=\(raw) 不是合法的 URL"
    case let .invalidNumber(name, raw):
      "环境变量 \(name)=\(raw) 不是合法的数字"
    }
  }
}
