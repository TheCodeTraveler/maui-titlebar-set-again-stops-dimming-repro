// A window of another app: activating it deactivates the repro's window the way a user's click elsewhere would
import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let window = NSWindow(contentRect: NSRect(x: 40, y: 40, width: 260, height: 120), styleMask: [.titled], backing: .buffered, defer: false)
window.title = "Another app"
window.makeKeyAndOrderFront(nil)
DispatchQueue.main.async { app.activate(ignoringOtherApps: true) }
app.run()
