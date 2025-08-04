import Foundation
import IINACore

print("IINA Headless Core CLI")

guard CommandLine.arguments.count > 1 else {
    print("Usage: iina-cli-windows <file_path_or_url>")
    exit(1)
}

let path = CommandLine.arguments[1]

print("Initializing player core...")
let player = PlayerCore()

print("Opening \(path)...")
player.openURLString(path)

// The PlayerCore now runs on its own dispatch queue, handling mpv events.
// In a real application, we would wait for a signal or event to exit.
// For this proof-of-concept, we'll just keep the main thread alive to allow
// mpv to start up and play for a bit.
print("Playback started. Press Ctrl+C to exit.")

// Keep the process alive.
RunLoop.main.run()
