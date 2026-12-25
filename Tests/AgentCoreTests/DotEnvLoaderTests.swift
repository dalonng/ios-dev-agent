import AgentCore
import Testing

@Suite("DotEnvLoader Tests")
struct DotEnvLoaderTests {
  @Test
  func `parses quotes, comments, and export prefix`() {
    let sample = """
    # Comment line
    OPENAI_API_KEY="sk-abc123456789"
    export OPENAI_MODEL='gpt-4o-mini'
    OPENAI_BASE_URL=https://generativelanguage.googleapis.com/v1beta/openai/
    """
    let parsed = DotEnvLoader.parse(sample)

    #expect(parsed["OPENAI_API_KEY"] == "sk-abc123456789")
    #expect(parsed["OPENAI_MODEL"] == "gpt-4o-mini")
    #expect(
      parsed["OPENAI_BASE_URL"]
        == "https://generativelanguage.googleapis.com/v1beta/openai/"
    )
  }
}
