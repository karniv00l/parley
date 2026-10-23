import Cocoa
import FlutterMacOS
import window_manager

class MainFlutterWindow: NSWindow {
  private var menuChannel: FlutterMethodChannel?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    menuChannel = FlutterMethodChannel(
      name: "parley/menu",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    wireSettingsMenuItem()

    super.awakeFromNib()
  }

  /// Points the app menu's "Settings… ⌘," item at the Flutter settings window.
  private func wireSettingsMenuItem() {
    guard let appMenu = NSApp.mainMenu?.items.first?.submenu,
      let item = appMenu.items.first(where: { $0.keyEquivalent == "," })
    else { return }
    item.title = "Settings…"
    item.target = self
    item.action = #selector(openSettings(_:))
  }

  @objc private func openSettings(_ sender: Any?) {
    menuChannel?.invokeMethod("openSettings", arguments: nil)
  }

  override public func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
    super.order(place, relativeTo: otherWin)
    hiddenWindowAtLaunch()
  }
}
