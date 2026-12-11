// rex-summon: Hyper+R target, called by a Karabiner shell_command.
// Shows Rex, or hides it when a Rex window is really in front.
//
// Why not Thor: Thor hides an app whenever it is the frontmost app. After
// closing Rex's last window (cmd+w), Rex stays frontmost with nothing on
// screen, so the first Hyper+R hid an invisible Rex and only the second
// press opened it. Found 2026-12-03 in the unified log (DoHide right
// before each Thor launch).
//
// Build: swiftc -O rex-summon.swift -o rex-summon
import Cocoa

let bundleID = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "com.superlogical.rex"
let ws = NSWorkspace.shared
let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first

// Owner of the topmost normal window on the current Space. Skips thin
// strips (< 60 pt tall) such as toolbar shadows and menu bar extras.
func frontWindowPID() -> pid_t? {
  let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
  guard let list = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] else { return nil }
  for w in list where (w[kCGWindowLayer as String] as? Int) == 0 {
    if let b = w[kCGWindowBounds as String] as? [String: Any], let h = b["Height"] as? Double, h < 60 { continue }
    return w[kCGWindowOwnerPID as String] as? pid_t
  }
  return nil
}

if let app, app.isActive, frontWindowPID() == app.processIdentifier {
  app.hide()
  exit(0)
}

guard let url = app?.bundleURL ?? ws.urlForApplication(withBundleIdentifier: bundleID) else { exit(1) }
let cfg = NSWorkspace.OpenConfiguration()
cfg.activates = true
ws.openApplication(at: url, configuration: cfg) { _, err in
  if let err { FileHandle.standardError.write("rex-summon: \(err.localizedDescription)\n".data(using: .utf8)!) }
  exit(err == nil ? 0 : 1)
}
RunLoop.main.run(until: Date().addingTimeInterval(3))
exit(0)
