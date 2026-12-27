import Foundation

/// Reads a UTF-8 text file inside the workspace with optional line range and character limit.
public struct ReadFileTool: AgentTool {
  public let name = "read_file"
  public let description = "读取工作区内的文本文件内容，支持通过 start_line 和 end_line 按行号分段查看，输出带行号。"

  public let parametersSchema: JSONValue = .object([
    "type": .string("object"),
    "required": .array([.string("path")]),
    "properties": .object([
      "path": .object([
        "type": .string("string"),
        "description": .string("相对于工作区根目录的文件路径，例如 'Package.swift'"),
      ]),
      "start_line": .object([
        "type": .string("integer"),
        "description": .string("起始行号（从 1 开始），可选"),
      ]),
      "end_line": .object([
        "type": .string("integer"),
        "description": .string("结束行号（包含该行，从 1 开始），可选"),
      ]),
    ]),
  ])

  private let resolver: WorkspacePathResolver
  private let maxCharacters: Int

  public init(workspaceRoot: URL, maxCharacters: Int = 8000) {
    resolver = WorkspacePathResolver(rootURL: workspaceRoot)
    self.maxCharacters = max(200, maxCharacters)
  }

  public func execute(arguments: [String: JSONValue]) async throws -> String {
    guard let rawPath = arguments["path"]?.stringValue,
          !rawPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    else {
      throw ToolError.missingArgument("path")
    }

    let targetURL = try resolver.resolve(rawPath)
    var isDir: ObjCBool = false
    guard FileManager.default.fileExists(atPath: targetURL.path, isDirectory: &isDir) else {
      throw ToolError.fileNotFound(rawPath)
    }
    guard !isDir.boolValue else {
      throw ToolError.notAFile(rawPath)
    }

    let data = try Data(contentsOf: targetURL)
    guard let content = String(data: data, encoding: .utf8) else {
      throw ToolError.executionFailed("文件 '\(rawPath)' 不是合法的 UTF-8 文本文件")
    }

    let allLines = content.components(separatedBy: .newlines)
    let totalLines = allLines.count
    let requestedStart = arguments["start_line"]?.intValue ?? 1
    let requestedEnd = arguments["end_line"]?.intValue ?? totalLines

    guard requestedStart >= 1 else {
      throw ToolError.invalidArgument(name: "start_line", expected: "大于等于 1 的整数")
    }
    guard requestedEnd >= requestedStart else {
      throw ToolError.invalidArgument(name: "end_line", expected: "大于等于 start_line 的整数")
    }

    let startIndex = min(requestedStart, totalLines) - 1
    let endIndex = min(requestedEnd, totalLines) - 1
    let relativePath = resolver.relativePath(for: targetURL)
    return renderLines(
      allLines,
      range: startIndex ... endIndex,
      relativePath: relativePath
    )
  }

  private func renderLines(
    _ allLines: [String],
    range: ClosedRange<Int>,
    relativePath: String
  ) -> String {
    var renderedLines: [String] = []
    var charCount = 0
    var truncated = false
    var lastIncludedLine = range.lowerBound

    for idx in range {
      let lineNumber = idx + 1
      let formatted = String(format: "%4d | %@", lineNumber, allLines[idx])
      if charCount + formatted.count + 1 > maxCharacters, !renderedLines.isEmpty {
        truncated = true
        break
      }
      renderedLines.append(formatted)
      charCount += formatted.count + 1
      lastIncludedLine = lineNumber
    }

    let header = "文件: \(relativePath) (显示第 \(range.lowerBound + 1)-\(lastIncludedLine) 行，共 \(allLines.count) 行)"
    var output = header + "\n" + renderedLines.joined(separator: "\n")
    if truncated {
      output += "\n... (内容超过 \(maxCharacters) 字符已截断，可用 start_line=\(lastIncludedLine + 1) 继续读取)"
    }
    return output
  }
}
