import AgentCore
import Foundation
import Testing

actor MockTransport: HTTPTransport {
  private var queuedResponses: [(statusCode: Int, body: Data)]
  private(set) var requests: [URLRequest] = []

  var lastRequest: URLRequest? {
    requests.last
  }

  init(statusCode: Int = 200, jsonString: String) {
    queuedResponses = [(statusCode, Data(jsonString.utf8))]
  }

  init(jsonStrings: [String], statusCode: Int = 200) {
    queuedResponses = jsonStrings.map { (statusCode, Data($0.utf8)) }
  }

  func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
    requests.append(request)
    let next = try #require(
      queuedResponses.isEmpty ? nil : queuedResponses.removeFirst(),
      "MockTransport ran out of queued responses after \(requests.count) request(s)"
    )
    let url = try #require(request.url)
    let response = try #require(
      HTTPURLResponse(
        url: url,
        statusCode: next.statusCode,
        httpVersion: "HTTP/1.1",
        headerFields: ["Content-Type": "application/json"]
      )
    )
    return (next.body, response)
  }
}
