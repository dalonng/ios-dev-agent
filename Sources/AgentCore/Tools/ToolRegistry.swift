import Foundation

/// Registry holding available `AgentTool` instances with deterministic definition ordering
/// and error-isolated execution so failures become model-readable observations.
public struct ToolRegistry: Sendable {
  private var orderedNames: [String] = []
  private var toolsByName: [String: any AgentTool] = [:]

  public init(_ tools: [any AgentTool] = []) {
    for tool in tools {
      register(tool)
    }
  }

  public mutating func register(_ tool: any AgentTool) {
    if toolsByName[tool.name] == nil {
      orderedNames.append(tool.name)
    }
    toolsByName[tool.name] = tool
  }

  public var names: [String] {
    orderedNames
  }

  public var definitions: [ToolDefinition] {
    orderedNames.compactMap { toolsByName[$0]?.definition }
  }

  public func tool(named name: String) -> any AgentTool? {
    toolsByName[name]
  }

  public func execute(name: String, rawArguments: String) async -> ToolExecutionOutcome {
    guard let tool = toolsByName[name] else {
      let available = orderedNames.isEmpty ? "无" : orderedNames.joined(separator: ", ")
      return ToolExecutionOutcome(
        output: "Error: 未知工具 '\(name)'。可用工具: \(available)",
        isError: true
      )
    }

    let arguments: [String: JSONValue]
    do {
      arguments = try JSONValue.parseJSONObject(from: rawArguments)
    } catch {
      return ToolExecutionOutcome(
        output: "Error: 工具 '\(name)' 参数不是合法 JSON 对象: \(error.localizedDescription)",
        isError: true
      )
    }

    do {
      let output = try await tool.execute(arguments: arguments)
      return ToolExecutionOutcome(output: output, isError: false)
    } catch {
      return ToolExecutionOutcome(
        output: "Error: 工具 '\(name)' 执行失败: \(error.localizedDescription)",
        isError: true
      )
    }
  }
}
