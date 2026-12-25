import Foundation

public protocol StructuredOutputSchema: Codable, Sendable {
  static var jsonSchemaDescription: String { get }
}
