import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let desiredSize = NSSize(width: 1240, height: 820)
    let origin = NSPoint(
      x: self.frame.origin.x,
      y: self.frame.origin.y
    )
    self.contentViewController = flutterViewController
    self.setFrame(NSRect(origin: origin, size: desiredSize), display: true)
    self.minSize = NSSize(width: 960, height: 640)
    self.title = "Flutter Bits Gallery"
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
