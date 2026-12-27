import Foundation

struct AgentCommandOptions {
  let task: String
  let workspacePath: String
  let maxSteps: Int
  let model: String?
  let quiet: Bool

  static func parse(_ args: [String]) throws -> AgentCommandOptions {
    let usage = "ios-agent agent <task> [--workspace <path>] [--max-steps <n>] "
      + "[--model <name>] [--quiet]"
    var positional: [String] = []
    var workspacePath = FileManager.default.currentDirectoryPath
    var maxSteps = 8
    var model: String?
    var quiet = false
    var index = 0

    while index < args.count {
      switch args[index] {
      case "--workspace":
        guard index + 1 < args.count else {
          throw CLIError.invalidArguments("缺少 --workspace 参数值。用法: \(usage)")
        }
        workspacePath = args[index + 1]
        index += 2
      case "--max-steps":
        guard index + 1 < args.count, let parsed = Int(args[index + 1]), parsed > 0 else {
          throw CLIError.invalidArguments("--max-steps 必须为正整数。用法: \(usage)")
        }
        maxSteps = parsed
        index += 2
      case "--model":
        guard index + 1 < args.count else {
          throw CLIError.invalidArguments("缺少 --model 参数值。用法: \(usage)")
        }
        model = args[index + 1]
        index += 2
      case "--quiet", "-q":
        quiet = true
        index += 1
      default:
        positional.append(args[index])
        index += 1
      }
    }

    guard !positional.isEmpty else {
      throw CLIError.invalidArguments("用法: \(usage)")
    }

    return AgentCommandOptions(
      task: positional.joined(separator: " "),
      workspacePath: workspacePath,
      maxSteps: maxSteps,
      model: model,
      quiet: quiet
    )
  }
}
