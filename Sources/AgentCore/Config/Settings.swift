import Foundation

public struct Settings: Sendable, Equatable {
  public static let placeholderKey = "sk-replace-with-your-key"
  public static let defaultBaseURLString = "https://api.openai.com/v1"

  public let apiKey: String
  public let baseURL: URL
  public let model: String
  public let fastModel: String
  public let priceInputPer1M: Double
  public let priceOutputPer1M: Double

  public init(
    apiKey: String,
    baseURL: URL,
    model: String,
    fastModel: String,
    priceInputPer1M: Double = 0.15,
    priceOutputPer1M: Double = 0.60
  ) {
    self.apiKey = apiKey
    self.baseURL = baseURL
    self.model = model
    self.fastModel = fastModel
    self.priceInputPer1M = priceInputPer1M
    self.priceOutputPer1M = priceOutputPer1M
  }

  public var maskedAPIKey: String {
    guard apiKey.count > 8 else {
      return String(repeating: "*", count: apiKey.count)
    }
    return "\(apiKey.prefix(6))...\(apiKey.suffix(4))"
  }

  public static func load(
    envFileURL: URL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
      .appendingPathComponent(".env"),
    environment: [String: String] = ProcessInfo.processInfo.environment,
    requireAPIKey: Bool = true
  ) throws -> Settings {
    let dotEnv = DotEnvLoader.parseFile(at: envFileURL)
    var merged = dotEnv
    for (key, value) in environment {
      merged[key] = value
    }

    let apiKey = (merged["OPENAI_API_KEY"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    if requireAPIKey, apiKey.isEmpty || apiKey == placeholderKey {
      throw ConfigError.missingAPIKey
    }

    let rawBaseURL = (merged["OPENAI_BASE_URL"] ?? "")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    let baseURLString = rawBaseURL.isEmpty ? defaultBaseURLString : rawBaseURL
    let normalizedBase = baseURLString.hasSuffix("/")
      ? String(baseURLString.dropLast())
      : baseURLString
    guard let baseURL = URL(string: normalizedBase), baseURL.scheme != nil else {
      throw ConfigError.invalidBaseURL(baseURLString)
    }

    let rawModel = (merged["OPENAI_MODEL"] ?? "")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    let model = rawModel.isEmpty ? "gpt-4o-mini" : rawModel

    let rawFastModel = (merged["OPENAI_FAST_MODEL"] ?? "")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    let fastModel = rawFastModel.isEmpty ? model : rawFastModel

    let priceIn = try parseDouble(named: "PRICE_INPUT_PER_1M", from: merged, default: 0.15)
    let priceOut = try parseDouble(named: "PRICE_OUTPUT_PER_1M", from: merged, default: 0.60)

    return Settings(
      apiKey: apiKey,
      baseURL: baseURL,
      model: model,
      fastModel: fastModel,
      priceInputPer1M: priceIn,
      priceOutputPer1M: priceOut
    )
  }

  private static func parseDouble(
    named key: String,
    from env: [String: String],
    default defaultValue: Double
  ) throws -> Double {
    guard let raw = env[key]?.trimmingCharacters(in: .whitespacesAndNewlines),
          !raw.isEmpty
    else {
      return defaultValue
    }
    guard let value = Double(raw) else {
      throw ConfigError.invalidNumber(name: key, raw: raw)
    }
    return value
  }
}
