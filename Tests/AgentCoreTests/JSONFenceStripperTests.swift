import AgentCore
import Testing

@Suite("JSONFenceStripper Tests")
struct JSONFenceStripperTests {
  @Test(
    arguments: [
      ("```json\n{\"a\": 1}\n```", "{\"a\": 1}"),
      ("  {\"a\": 1}  ", "{\"a\": 1}"),
      ("```\n{\"b\": 2}\n```", "{\"b\": 2}"),
    ]
  )
  func `strips optional markdown wrappers`(input: String, expected: String) {
    #expect(JSONFenceStripper.strip(input) == expected)
  }
}
