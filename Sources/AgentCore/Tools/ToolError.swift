import Foundation

public enum ToolError: Error, LocalizedError, Sendable, Equatable {
  case missingArgument(String)
  case invalidArgument(name: String, expected: String)
  case pathOutsideWorkspace(String)
  case fileNotFound(String)
  case notADirectory(String)
  case notAFile(String)
  case executionFailed(String)

  public var errorDescription: String? {
    switch self {
    case let .missingArgument(name):
      "缺少必需参数: \(name)"
    case let .invalidArgument(name, expected):
      "参数 '\(name)' 格式无效，期望: \(expected)"
    case let .pathOutsideWorkspace(path):
      "路径越界，拒绝访问工作区之外的路径: \(path)"
    case let .fileNotFound(path):
      "路径不存在: \(path)"
    case let .notADirectory(path):
      "目标路径不是目录: \(path)"
    case let .notAFile(path):
      "目标路径不是普通文件: \(path)"
    case let .executionFailed(message):
      message
    }
  }
}
