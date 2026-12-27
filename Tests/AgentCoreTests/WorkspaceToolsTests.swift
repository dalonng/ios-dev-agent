import AgentCore
import Foundation
import Testing

@Suite("Workspace Tools & Registry Tests")
struct WorkspaceToolsTests {
  private func makeTempWorkspace() throws -> URL {
    let root = FileManager.default.temporaryDirectory
      .appendingPathComponent("ios-dev-agent-tests-\(UUID().uuidString)", isDirectory: true)
    let fm = FileManager.default
    try fm.createDirectory(at: root, withIntermediateDirectories: true)
    try fm.createDirectory(
      at: root.appendingPathComponent("Sources"),
      withIntermediateDirectories: true
    )
    try fm.createDirectory(
      at: root.appendingPathComponent(".git"),
      withIntermediateDirectories: true
    )
    try fm.createDirectory(
      at: root.appendingPathComponent(".build"),
      withIntermediateDirectories: true
    )

    try "// swift-tools-version: 6.4\nlet name = \"demo\"\n"
      .write(to: root.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)
    try "line1\nline2\nline3\nline4\nline5"
      .write(
        to: root.appendingPathComponent("Sources/App.swift"),
        atomically: true,
        encoding: .utf8
      )
    try "hidden".write(
      to: root.appendingPathComponent(".env"),
      atomically: true,
      encoding: .utf8
    )
    try "git-data".write(
      to: root.appendingPathComponent(".git/HEAD"),
      atomically: true,
      encoding: .utf8
    )
    return root
  }

  @Test
  func `list_directory lists files, ignores .git and .build, and hides dotfiles by default`(
  ) async throws {
    let root = try makeTempWorkspace()
    defer { try? FileManager.default.removeItem(at: root) }

    let tool = ListDirectoryTool(workspaceRoot: root)
    let output = try await tool.execute(arguments: ["max_depth": .int(2)])

    #expect(output.contains("Sources/"))
    #expect(output.contains("App.swift"))
    #expect(output.contains("Package.swift"))
    #expect(!output.contains(".git"))
    #expect(!output.contains(".build"))
    #expect(!output.contains(".env"))
  }

  @Test
  func `read_file reads line ranges and truncates oversized content`() async throws {
    let root = try makeTempWorkspace()
    defer { try? FileManager.default.removeItem(at: root) }

    let tool = ReadFileTool(workspaceRoot: root)
    let slice = try await tool.execute(
      arguments: [
        "path": .string("Sources/App.swift"),
        "start_line": .int(2),
        "end_line": .int(4),
      ]
    )

    #expect(slice.contains("显示第 2-4 行，共 5 行"))
    #expect(slice.contains("2 | line2"))
    #expect(slice.contains("4 | line4"))
    #expect(!slice.contains("1 | line1"))
    #expect(!slice.contains("5 | line5"))

    let largeContent = (1 ... 100)
      .map { "line \($0): " + String(repeating: "x", count: 40) }
      .joined(separator: "\n")
    try largeContent.write(
      to: root.appendingPathComponent("Large.txt"),
      atomically: true,
      encoding: .utf8
    )

    let cappedTool = ReadFileTool(workspaceRoot: root, maxCharacters: 250)
    let cappedOutput = try await cappedTool.execute(arguments: ["path": .string("Large.txt")])
    #expect(cappedOutput.contains("已截断"))
    #expect(cappedOutput.contains("start_line="))
  }

  @Test
  func `get_workspace_info detects Swift package markers and top-level directories`() async throws {
    let root = try makeTempWorkspace()
    defer { try? FileManager.default.removeItem(at: root) }

    let tool = ProjectMetadataTool(workspaceRoot: root)
    let output = try await tool.execute(arguments: [:])

    #expect(output.contains("Package.swift"))
    #expect(output.contains("Sources"))
    #expect(output.contains("Timestamp:"))
  }

  @Test(arguments: ["../outside.txt", "/etc/hosts", "Sources/../../secret.txt"])
  func `workspace path resolver rejects traversal outside root`(badPath: String) throws {
    let root = try makeTempWorkspace()
    defer { try? FileManager.default.removeItem(at: root) }

    let resolver = WorkspacePathResolver(rootURL: root)
    #expect(throws: ToolError.self) {
      _ = try resolver.resolve(badPath)
    }
  }

  @Test
  func `tool registry isolates unknown tool, invalid JSON, and execution errors`() async throws {
    let root = try makeTempWorkspace()
    defer { try? FileManager.default.removeItem(at: root) }

    let registry = ToolRegistry.makeDefaultWorkspaceRegistry(workspaceRoot: root)
    #expect(registry.names == ["get_workspace_info", "list_directory", "read_file"])

    let unknown = await registry.execute(name: "run_shell", rawArguments: "{}")
    #expect(unknown.isError)
    #expect(unknown.output.contains("未知工具"))

    let badJSON = await registry.execute(name: "read_file", rawArguments: "{broken")
    #expect(badJSON.isError)
    #expect(badJSON.output.contains("合法 JSON"))

    let missingFile = await registry.execute(
      name: "read_file",
      rawArguments: "{\"path\":\"DoesNotExist.swift\"}"
    )
    #expect(missingFile.isError)
    #expect(missingFile.output.contains("路径不存在"))
  }
}
