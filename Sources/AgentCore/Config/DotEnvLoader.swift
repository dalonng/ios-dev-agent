import Foundation

public enum DotEnvLoader {
  public static func parseFile(at url: URL) -> [String: String] {
    guard let content = try? String(contentsOf: url, encoding: .utf8) else {
      return [:]
    }
    return parse(content)
  }

  public static func parse(_ content: String) -> [String: String] {
    var result: [String: String] = [:]
    for rawLine in content.components(separatedBy: .newlines) {
      let line = rawLine.trimmingCharacters(in: .whitespaces)
      if line.isEmpty || line.hasPrefix("#") {
        continue
      }
      guard let separator = line.firstIndex(of: "=") else {
        continue
      }
      var key = String(line[..<separator]).trimmingCharacters(in: .whitespaces)
      if key.hasPrefix("export ") {
        key = String(key.dropFirst("export ".count)).trimmingCharacters(in: .whitespaces)
      }
      var value = String(line[line.index(after: separator)...])
        .trimmingCharacters(in: .whitespaces)
      if isQuoted(value) {
        value = String(value.dropFirst().dropLast())
      }
      if !key.isEmpty {
        result[key] = value
      }
    }
    return result
  }

  private static func isQuoted(_ value: String) -> Bool {
    guard value.count >= 2 else {
      return false
    }
    let isDouble = value.hasPrefix("\"") && value.hasSuffix("\"")
    let isSingle = value.hasPrefix("'") && value.hasSuffix("'")
    return isDouble || isSingle
  }
}
