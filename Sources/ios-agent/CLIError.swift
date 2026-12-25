import Foundation

enum CLIError: Error, LocalizedError {
  case invalidArguments(String)

  var errorDescription: String? {
    switch self {
    case let .invalidArguments(message):
      message
    }
  }
}
