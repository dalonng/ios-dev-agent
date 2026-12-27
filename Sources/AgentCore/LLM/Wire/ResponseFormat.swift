import Foundation

enum ResponseFormat: Encodable, Equatable, Sendable {
  case text
  case jsonObject

  private enum CodingKeys: String, CodingKey {
    case type
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch self {
    case .text:
      try container.encode("text", forKey: .type)
    case .jsonObject:
      try container.encode("json_object", forKey: .type)
    }
  }
}
