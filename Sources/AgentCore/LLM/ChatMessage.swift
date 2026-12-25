import Foundation

public struct ChatMessage: Codable, Sendable, Equatable {
  public let role: ChatRole
  public let content: String

  public init(role: ChatRole, content: String) {
    self.role = role
    self.content = content
  }
}
