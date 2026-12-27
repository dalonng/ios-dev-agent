import Foundation

/// Type-safe, Sendable JSON value representation for zero-dependency tool schemas and arguments.
public enum JSONValue: Sendable, Equatable {
  case null
  case bool(Bool)
  case int(Int)
  case double(Double)
  case string(String)
  case array([JSONValue])
  case object([String: JSONValue])

  public var stringValue: String? {
    if case let .string(value) = self { return value }
    return nil
  }

  public var intValue: Int? {
    switch self {
    case let .int(value):
      value
    case let .double(value)
      where value.rounded() == value && value >= Double(Int.min) && value <= Double(Int.max):
      Int(value)
    default:
      nil
    }
  }

  public var doubleValue: Double? {
    switch self {
    case let .double(value):
      value
    case let .int(value):
      Double(value)
    default:
      nil
    }
  }

  public var boolValue: Bool? {
    if case let .bool(value) = self { return value }
    return nil
  }

  public var arrayValue: [JSONValue]? {
    if case let .array(value) = self { return value }
    return nil
  }

  public var objectValue: [String: JSONValue]? {
    if case let .object(value) = self { return value }
    return nil
  }

  public subscript(key: String) -> JSONValue? {
    guard case let .object(dict) = self else { return nil }
    return dict[key]
  }

  /// Parses a JSON object string (such as OpenAI `function.arguments`) into a dictionary.
  /// Empty or whitespace-only strings are treated as an empty object `{}`.
  public static func parseJSONObject(from raw: String) throws -> [String: JSONValue] {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.isEmpty {
      return [:]
    }
    guard let data = trimmed.data(using: .utf8) else {
      throw DecodingError.dataCorrupted(
        DecodingError.Context(codingPath: [], debugDescription: "Invalid UTF-8 JSON string")
      )
    }
    let value = try JSONDecoder().decode(JSONValue.self, from: data)
    guard case let .object(dict) = value else {
      throw DecodingError.typeMismatch(
        [String: JSONValue].self,
        DecodingError.Context(
          codingPath: [],
          debugDescription: "Expected top-level JSON object for tool arguments"
        )
      )
    }
    return dict
  }
}

extension JSONValue: Codable {
  public init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    if container.decodeNil() {
      self = .null
    } else if let bool = try? container.decode(Bool.self) {
      self = .bool(bool)
    } else if let int = try? container.decode(Int.self) {
      self = .int(int)
    } else if let double = try? container.decode(Double.self) {
      self = .double(double)
    } else if let string = try? container.decode(String.self) {
      self = .string(string)
    } else if let array = try? container.decode([JSONValue].self) {
      self = .array(array)
    } else if let object = try? container.decode([String: JSONValue].self) {
      self = .object(object)
    } else {
      throw DecodingError.dataCorruptedError(
        in: container,
        debugDescription: "Unsupported JSON value"
      )
    }
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    switch self {
    case .null:
      try container.encodeNil()
    case let .bool(value):
      try container.encode(value)
    case let .int(value):
      try container.encode(value)
    case let .double(value):
      try container.encode(value)
    case let .string(value):
      try container.encode(value)
    case let .array(value):
      try container.encode(value)
    case let .object(value):
      try container.encode(value)
    }
  }
}
