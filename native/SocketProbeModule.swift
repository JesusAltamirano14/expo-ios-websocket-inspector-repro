internal import ExpoModulesCore
import Foundation

final class SocketProbeModule: Module {
  func definition() -> ModuleDefinition {
    Name("SocketProbe")

    AsyncFunction("probe") { (excludeInspector: Bool) async -> String in
      let config = URLSessionConfiguration.default
      let inspectorClass = "EXRequestInterceptorProtocol"
      let handlers = config.protocolClasses ?? []
      guard handlers.contains(where: { NSStringFromClass($0) == inspectorClass }) else {
        return "Inspector absent. Open an iOS development build with the Expo inspector enabled."
      }
      if excludeInspector {
        config.protocolClasses = handlers.filter { NSStringFromClass($0) != inspectorClass }
      }
      config.timeoutIntervalForRequest = 8
      let session = URLSession(configuration: config)
      let path = excludeInspector ? "excluded" : "default"
      let url = URL(string: "ws://127.0.0.1:18765/" + path)!
      let task = session.webSocketTask(with: url)
      defer {
        task.cancel(with: .normalClosure, reason: nil)
        session.invalidateAndCancel()
      }
      task.resume()
      do {
        try await withCheckedThrowingContinuation { (completion: CheckedContinuation<Void, Error>) in
          task.sendPing { error in
            if let error {
              completion.resume(throwing: error)
            } else {
              completion.resume()
            }
          }
        }
        return "HTTP \((task.response as? HTTPURLResponse)?.statusCode ?? 0), pong"
      } catch {
        let failure = error as NSError
        return "HTTP \((task.response as? HTTPURLResponse)?.statusCode ?? 0), \(failure.domain) \(failure.code)"
      }
    }
  }
}
