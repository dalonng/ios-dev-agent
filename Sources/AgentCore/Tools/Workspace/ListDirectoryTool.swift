import Foundation

/// Lists files and subdirectories inside the workspace with depth and entry limits.
public struct ListDirectoryTool: AgentTool {
  public let name = "list_directory"
  public let description = "列出工作区内指定目录的文件和子目录树，默认忽略 .git/.build 等构建产物目录。"

  public let parametersSchema: JSONValue = .object([
    "type": .string("object"),
    "properties": .object([
      "path": .object([
        "type": .string("string"),
        "description": .string("相对于工作区根目录的路径，默认为 '.'"),
      ]),
      "max_depth": .object([
        "type": .string("integer"),
        "description": .string("最大递归深度（1-5），默认为 2"),
      ]),
      "include_hidden": .object([
        "type": .string("boolean"),
        "description": .string("是否包含以 '.' 开头的隐藏文件/目录，默认为 false"),
      ]),
    ]),
  ])

  private static let ignoredNames: Set<String> = [
    ".git",
    ".build",
    ".swiftpm",
    "DerivedData",
    "node_modules",
    ".DS_Store",
  ]

  private let resolver: WorkspacePathResolver
  private let maxEntries: Int

  public init(workspaceRoot: URL, maxEntries: Int = 200) {
    resolver = WorkspacePathResolver(rootURL: workspaceRoot)
    self.maxEntries = max(1, maxEntries)
  }

  public func execute(arguments: [String: JSONValue]) async throws -> String {
    let rawPath = arguments["path"]?.stringValue ?? "."
    let maxDepth = min(max(arguments["max_depth"]?.intValue ?? 2, 1), 5)
    let includeHidden = arguments["include_hidden"]?.boolValue ?? false

    let targetURL = try resolver.resolve(rawPath)
    var isDir: ObjCBool = false
    guard FileManager.default.fileExists(atPath: targetURL.path, isDirectory: &isDir) else {
      throw ToolError.fileNotFound(rawPath)
    }
    guard isDir.boolValue else {
      throw ToolError.notADirectory(rawPath)
    }

    var state = TraversalState()
    let options = TraversalOptions(maxDepth: maxDepth, includeHidden: includeHidden)
    collectEntries(in: targetURL, currentDepth: 1, options: options, state: &state)

    let displayRoot = resolver.relativePath(for: targetURL)
    if state.lines.isEmpty {
      return "目录 '\(displayRoot)' 为空。"
    }
    var result = "目录 '\(displayRoot)' (max_depth=\(maxDepth)):\n"
      + state.lines.joined(separator: "\n")
    if state.truncated {
      result += "\n... (结果已截断，最多显示 \(maxEntries) 项；请缩小 path 或 max_depth)"
    }
    return result
  }

  private struct TraversalOptions {
    let maxDepth: Int
    let includeHidden: Bool
  }

  private struct TraversalState {
    var lines: [String] = []
    var truncated = false
  }

  private func collectEntries(
    in directory: URL,
    currentDepth: Int,
    options: TraversalOptions,
    state: inout TraversalState
  ) {
    let fm = FileManager.default
    guard let children = try? fm.contentsOfDirectory(
      at: directory,
      includingPropertiesForKeys: [.isDirectoryKey],
      options: []
    ) else {
      return
    }

    let sorted = children.sorted { lhs, rhs in
      let lDir = isDirectory(lhs)
      let rDir = isDirectory(rhs)
      if lDir != rDir { return lDir }
      return lhs.lastPathComponent.localizedStandardCompare(rhs.lastPathComponent)
        == .orderedAscending
    }

    for child in sorted {
      let itemName = child.lastPathComponent
      if Self.ignoredNames.contains(itemName) { continue }
      if !options.includeHidden, itemName.hasPrefix(".") { continue }

      if state.lines.count >= maxEntries {
        state.truncated = true
        return
      }

      let indent = String(repeating: "  ", count: currentDepth - 1)
      let childIsDir = isDirectory(child)
      let suffix = childIsDir ? "/" : ""
      state.lines.append("\(indent)- \(itemName)\(suffix)")

      if childIsDir, currentDepth < options.maxDepth {
        collectEntries(
          in: child,
          currentDepth: currentDepth + 1,
          options: options,
          state: &state
        )
        if state.truncated { return }
      }
    }
  }

  private func isDirectory(_ url: URL) -> Bool {
    (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
  }
}
