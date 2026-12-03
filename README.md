# Expo SDK 58 iOS network inspector and native WebSockets

This development app makes two native WebSocket connections to the same local server on an iOS simulator. The first uses the default URL session configuration. The second removes only Expo's request interceptor from a fresh configuration. The server accepts both connections and responds automatically to WebSocket pings.

## Quick reproduction with the published 58.2.1 inspector

Use a Mac with Xcode and a booted iOS simulator. Run `npm ci`, then `npm run server` from this directory. In a second terminal run `python3 probe/run.py`. Set `SIMULATOR_UDID` if more than one simulator is booted. The probe compiles the published inspector from npm in a temporary directory. It checks Apple's native WebSocket with the default transport, with Expo's interceptor registered, and with a test variant that lets WebSocket upgrades pass through.

```text
baseline: HTTP 101, pong
inspector: HTTP 101, NSURLErrorDomain -1005
skip-upgrade: HTTP 101, pong
```

This path was verified with Xcode 27.0, SDK 58.1.1's inspector, and the loopback server. It does not require a development client build.

## Run inside an iOS development app

Use a Mac with CocoaPods, a booted iOS simulator, and Node.js 22.13 or newer in the Node 22 series. The project pins the published `expo-dev-launcher@58.0.14` for Xcode 27.0 compatibility because the toolbar in launcher 58.1.0 uses a SwiftUI API introduced in iOS 27.1. Both test paths use the published `expo-modules-core@58.2.1` inspector. Run these commands from this directory.

1. Install the pinned dependencies with `npm ci`.
2. In one terminal, start the loopback server with `npm run server`. It listens on `127.0.0.1:18765`.
3. In a second terminal, run `npm run ios` and open the development build on the simulator. Expo's iOS network inspector is enabled by default.
4. Read both results on screen. Tap **Run again** to repeat. The server terminal shows which connection sent a ping after the HTTP upgrade.

Both attempts are expected to get HTTP 101 and a pong. The affected behavior is HTTP 101 followed by `NSURLErrorDomain -1005` for the default session, and HTTP 101 followed by a pong for the session that excludes the inspector.

The test initiates the connection with Apple's `URLSession.webSocketTask(with:)` in [SocketProbeModule.swift](native/SocketProbeModule.swift). The JS screen only invokes the probe and displays its results. The server runs on the Mac's loopback interface, which is accessible from the iOS simulator.

