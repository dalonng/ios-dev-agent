import AgentCore
import Foundation
import Testing

@Suite("JSONValue Tests")
struct JSONValueTests {
  @Test
  func `round-trip encoding preserves bool, int, double, null, and nested collections`() throws {
    let original: JSONValue = .object([
      "flag": .bool(true),
      "count": .int(42),
      "ratio": .double(3.5),
      "empty": .null,
      "title": .string("Swift"),
      "tags": .array([.string("ios"), .int(6), .bool(false)]),
    ])

    let data = try JSONEncoder().encode(original)
    let decoded = try JSONDecoder().decode(JSONValue.self, from: data)

    #expect(decoded == original)
    #expect(decoded["flag"]?.boolValue == true)
    #expect(decoded["count"]?.intValue == 42)
    #expect(decoded["ratio"]?.doubleValue == 3.5)
    #expect(decoded["title"]?.stringValue == "Swift")
    #expect(decoded["tags"]?.arrayValue?.count == 3)
  }

  @Test(arguments: ["", "   ", "{}"])
  func `parseJSONObject treats empty or blank JSON as empty dictionary`(raw: String) throws {
    let parsed = try JSONValue.parseJSONObject(from: raw)
    #expect(parsed.isEmpty)
  }

  @Test(arguments: ["[1, 2, 3]", "\"hello\"", "{invalid json"])
  func `parseJSONObject rejects non-object or malformed JSON`(raw: String) {
    #expect(throws: (any Error).self) {
      _ = try JSONValue.parseJSONObject(from: raw)
    }
  }
}
