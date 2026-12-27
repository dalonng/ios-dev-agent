import Foundation

public extension ToolRegistry {
  /// Builds a registry pre-populated with safe, read-only workspace inspection tools.
  static func makeDefaultWorkspaceRegistry(workspaceRoot: URL) -> ToolRegistry {
    ToolRegistry([
      ProjectMetadataTool(workspaceRoot: workspaceRoot),
      ListDirectoryTool(workspaceRoot: workspaceRoot),
      ReadFileTool(workspaceRoot: workspaceRoot),
    ])
  }
}
