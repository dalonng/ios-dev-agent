import Foundation

/// Structured triage output — the Swift Codable counterpart to Python's Pydantic TaskTriage.
public struct TaskTriage: StructuredOutputSchema, Equatable {
  public let category: TaskCategory
  public let summary: String
  public let suspectedAreas: [String]
  public let suggestedNextSteps: [String]
  public let complexity: TaskComplexity

  public init(
    category: TaskCategory,
    summary: String,
    suspectedAreas: [String],
    suggestedNextSteps: [String],
    complexity: TaskComplexity
  ) {
    self.category = category
    self.summary = summary
    self.suspectedAreas = suspectedAreas
    self.suggestedNextSteps = suggestedNextSteps
    self.complexity = complexity
  }

  enum CodingKeys: String, CodingKey {
    case category
    case summary
    case suspectedAreas = "suspected_areas"
    case suggestedNextSteps = "suggested_next_steps"
    case complexity
  }

  public static let jsonSchemaDescription: String = """
  {
    "type": "object",
    "required": ["category", "summary", "suspected_areas", "suggested_next_steps", "complexity"],
    "properties": {
      "category": {
        "type": "string",
        "enum": ["bug_fix", "performance", "code_review", "architecture", "testing", "other"],
        "description": "最匹配的 iOS 开发任务类别"
      },
      "summary": {
        "type": "string",
        "description": "一句话概括核心问题"
      },
      "suspected_areas": {
        "type": "array",
        "items": { "type": "string" },
        "description": "可能涉及的 iOS 技术模块（如 SwiftUI、Swift Concurrency、Combine、CoreData 等）"
      },
      "suggested_next_steps": {
        "type": "array",
        "items": { "type": "string" },
        "description": "建议按顺序执行的 2-4 个排查或开发步骤"
      },
      "complexity": {
        "type": "string",
        "enum": ["low", "medium", "high"],
        "description": "预估复杂度"
      }
    }
  }
  """
}
