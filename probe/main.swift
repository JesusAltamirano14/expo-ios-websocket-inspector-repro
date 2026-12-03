import Darwin
import Foundation

final class Probe: NSObject, URLSessionWebSocketDelegate, @unchecked Sendable {
  func urlSession(_ session: URLSession, webSocketTask task: URLSessionWebSocketTask,
                  didOpenWithProtocol protocolName: String?) {
    task.sendPing { error in
      if let error {
        print("Ping failed: " + error.localizedDescription)
        exit(2)
      }
      print("HTTP \((task.response as? HTTPURLResponse)?.statusCode ?? 0), pong")
      exit(0)
    }
  }

  func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
    let failure = error as NSError?
    print("HTTP \((task.response as? HTTPURLResponse)?.statusCode ?? 0), \(failure?.domain ?? "none") \(failure?.code ?? 0)")
    exit(1)
  }
}

let mode = CommandLine.arguments[1]
let config = URLSessionConfiguration.default
if mode != "baseline" {
  config.protocolClasses = [ExpoRequestInterceptorProtocol.self] + (config.protocolClasses ?? [])
}
let delegate = Probe()
let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
session.webSocketTask(with: URL(string: "ws://127.0.0.1:18765/" + mode)!).resume()
DispatchQueue.global().asyncAfter(deadline: .now() + 10) { print("Timed out"); exit(2) }
RunLoop.main.run()
