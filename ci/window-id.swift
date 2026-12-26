// Prints the number of the on-screen window of a process, for screencapture -l
import CoreGraphics
import Foundation

let pid = Int32(CommandLine.arguments[1])!
let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
if let window = windows.first(where: { ($0[kCGWindowOwnerPID as String] as! Int32) == pid && ($0[kCGWindowLayer as String] as! Int) == 0 }) {
    print(window[kCGWindowNumber as String]!)
}
