import Foundation

/// Returns lightweight workspace metadata, detected Swift/iOS project markers, and current time.
public struct ProjectMetadataTool: AgentTool {
  public let name = "get_workspace_info"
  public let description = "获取当前工作区的基本信息，包括目录名、检测到的 Swift/iOS 工程标记文件、顶层目录以及当前时间。"

  public let parametersSchema: JSONValue = .object([
    "type": .string("object"),
    "properties": .object([:]),
  ])

  private let resolver: WorkspacePathResolver

  public init(workspaceRoot: URL) {
    resolver = WorkspacePathResolver(rootURL: workspaceRoot)
  }

  public func execute(arguments _: [String: JSONValue]) async throws -> String {
    let rootURL = resolver.rootURL
    let fm = FileManager.default
    let entries = (try? fm.contentsOfDirectory(
      at: rootURL,
      includingPropertiesForKeys: [.isDirectoryKey],
      options: []
    )) ?? []

    let names = entries.map(\.lastPathComponent).sorted()
    let knownMarkers = [
      "Package.swift",
      "Podfile",
      "Cartfile",
      "project.yml",
      "Tuist.swift",
      "justfile",
      "README.md",
    ]
    var markers = knownMarkers.filter { names.contains($0) }
    markers.append(
      contentsOf: names.filter { $0.hasSuffix(".xcodeproj") || $0.hasSuffix(".xcworkspace") }
    )

    let topDirectories = entries
      .filter { url in
        let name = url.lastPathComponent
        guard !name.hasPrefix(".") else { return false }
        return (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
      }
      .map(\.lastPathComponent)
      .sorted()

    let timestamp = ISO8601DateFormatter().string(from: Date())
    let markerSummary = markers.isEmpty ? "未检测到常见工程文件" : markers.joined(separator: ", ")
    let dirSummary = topDirectories.isEmpty ? "无" : topDirectories.joined(separator: ", ")

    return """
    Workspace: \(rootURL.lastPathComponent)
    Path: \(rootURL.path)
    Timestamp: \(timestamp)
    Project Markers: \(markerSummary)
    Top-level Directories: \(dirSummary)
    """
  }
}
