import Foundation

public enum TaskCategory: String, Codable, Sendable, Equatable {
  case bugFix = "bug_fix"
  case performance
  case codeReview = "code_review"
  case architecture
  case testing
  case other
}
