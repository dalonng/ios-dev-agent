import Foundation

public enum ChatRole: String, Codable, Sendable, Equatable {
  case system
  case user
  case assistant
  case tool
}
