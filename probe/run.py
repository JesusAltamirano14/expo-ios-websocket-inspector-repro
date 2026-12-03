"""Run the published Expo 58.2.1 inspector with Apple's WebSocket client."""
from pathlib import Path
import os
import platform
import subprocess
import tarfile
import tempfile


def main():
    probe = Path(__file__).resolve().parent
    device = os.environ.get("SIMULATOR_UDID", "booted")
    sdk = subprocess.check_output(
        ["xcrun", "--sdk", "iphonesimulator", "--show-sdk-path"], text=True
    ).strip()
    with tempfile.TemporaryDirectory() as directory:
        work = Path(directory)
        subprocess.run(["npm", "pack", "expo-modules-core@58.2.1", "--silent"], cwd=work, check=True)
        sources = []
        with tarfile.open(work / "expo-modules-core-58.2.1.tgz") as archive:
            for name in ("CdpNetworkTypes", "ExpoRequestCdpInterceptor", "ExpoRequestInterceptorProtocol",
                         "URLAuthenticationChallengeForwardSender", "URLRequest+httpBodyData", "URLSessionSessionDelegateProxy"):
                source = work / (name + ".swift")
                contents = archive.extractfile("package/ios/DevTools/" + source.name).read().decode()
                # These files share Foundation imports in the CocoaPods target.
                source.write_text("import Foundation\n" + contents)
                sources.append(str(source))
        build = ["xcrun", "--sdk", "iphonesimulator", "swiftc", "-swift-version", "5",
                 "-target", platform.machine() + "-apple-ios17.0-simulator", "-sdk", sdk,
                 "-module-cache-path", str(work / "cache"), *sources, str(probe / "main.swift"),
                 "-o", str(work / "probe")]
        subprocess.run(build, check=True)
        for mode in ("baseline", "inspector", "skip-upgrade"):
            if mode == "skip-upgrade":
                source = work / "ExpoRequestInterceptorProtocol.swift"
                marker = "    guard let scheme = request.url?.scheme else {"
                guard = '    if request.value(forHTTPHeaderField: "Upgrade")?.lowercased() == "websocket" { return false }'
                original = source.read_text()
                assert original.count(marker) == 1
                source.write_text(original.replace(marker, guard + "\n" + marker))
                subprocess.run(build, check=True)
            result = subprocess.run(
                ["xcrun", "simctl", "spawn", device, str(work / "probe"), mode],
                capture_output=True, text=True, timeout=25,
            )
            print(f"{mode}: {result.stdout.strip()}", flush=True)
            expected = "HTTP 101, NSURLErrorDomain -1005" if mode == "inspector" else "HTTP 101, pong"
            if expected not in result.stdout:
                raise SystemExit("Unexpected outcome. " + result.stderr.strip())


if __name__ == "__main__":
    main()
