import Foundation

/// Strips optional ```json ... ``` markdown fences returned by some OpenAI-compatible endpoints.
public enum JSONFenceStripper {
  public static func strip(_ text: String) -> String {
    var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard cleaned.hasPrefix("```") else {
      return cleaned
    }
    var lines = cleaned.components(separatedBy: .newlines)
    if let first = lines.first, first.hasPrefix("```") {
      lines.removeFirst()
    }
    if let last = lines.last, last.trimmingCharacters(in: .whitespaces) == "```" {
      lines.removeLast()
    }
    cleaned = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    return cleaned
  }
}
