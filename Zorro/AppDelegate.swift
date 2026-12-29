import AppKit

/// Zorro for Mac is a single setup window, so closing it quits the app.
@main
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }
}
