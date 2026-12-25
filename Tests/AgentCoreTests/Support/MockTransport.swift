import AgentCore
import Foundation
import Testing

actor MockTransport: HTTPTransport {
  let statusCode: Int
  let responseBody: Data
  private(set) var lastRequest: URLRequest?

  init(statusCode: Int = 200, jsonString: String) {
    self.statusCode = statusCode
    responseBody = Data(jsonString.utf8)
  }

  func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
    lastRequest = request
    let url = try #require(request.url)
    let response = try #require(
      HTTPURLResponse(
        url: url,
        statusCode: statusCode,
        httpVersion: "HTTP/1.1",
        headerFields: ["Content-Type": "application/json"]
      )
    )
    return (responseBody, response)
  }
}
