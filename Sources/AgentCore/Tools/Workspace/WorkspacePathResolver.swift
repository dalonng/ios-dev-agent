import Foundation

/// Resolves user/model-supplied paths safely within a fixed workspace root directory.
public struct WorkspacePathResolver: Sendable {
  public let rootURL: URL

  public init(rootURL: URL) {
    self.rootURL = rootURL.resolvingSymlinksInPath().standardizedFileURL
  }

  /// Resolves a relative (or workspace-contained absolute) path and rejects any escape outside
  /// root.
  public func resolve(_ rawPath: String) throws -> URL {
    let trimmed = rawPath.trimmingCharacters(in: .whitespacesAndNewlines)
    let candidate: URL = if trimmed.isEmpty || trimmed == "." {
      rootURL
    } else if trimmed.hasPrefix("/") {
      URL(fileURLWithPath: trimmed)
    } else {
      rootURL.appendingPathComponent(trimmed)
    }

    let resolved = candidate.resolvingSymlinksInPath().standardizedFileURL
    let rootPath = rootURL.path
    let targetPath = resolved.path
    let prefix = rootPath.hasSuffix("/") ? rootPath : "\(rootPath)/"

    guard targetPath == rootPath || targetPath.hasPrefix(prefix) else {
      throw ToolError.pathOutsideWorkspace(rawPath)
    }
    return resolved
  }

  public func relativePath(for url: URL) -> String {
    let resolved = url.resolvingSymlinksInPath().standardizedFileURL.path
    let rootPath = rootURL.path
    if resolved == rootPath {
      return "."
    }
    let prefix = rootPath.hasSuffix("/") ? rootPath : "\(rootPath)/"
    if resolved.hasPrefix(prefix) {
      return String(resolved.dropFirst(prefix.count))
    }
    return resolved
  }
}
