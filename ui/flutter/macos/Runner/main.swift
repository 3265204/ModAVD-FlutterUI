import Cocoa
import FlutterMacOS

/// A programmatic Flutter host for the command-line-tools build. The native
/// menu handles only standard macOS keyboard and window operations.
final class AppDelegate: FlutterAppDelegate {
    private var host: NSWindow?
    private var bridge: NextBridge?

    override func applicationDidFinishLaunching(_ notification: Notification) {
        let project = FlutterDartProject()
        project.dartEntrypointArguments = Array(CommandLine.arguments.dropFirst())
        let view = FlutterViewController(project: project)
        FileSelectorPlugin.register(with: view.registrar(forPlugin: "FileSelectorPlugin"))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1120, height: 740),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        window.title = "ModAVD"
        window.isReleasedWhenClosed = false
        host = window
        mainFlutterWindow = window
        bridge = NextBridge(view, window: window)
        let frame = window.frame
        window.contentViewController = view
        window.setFrame(frame, display: true)
        window.contentMinSize = NSSize(width: 780, height: 540)
        window.center()
        window.setFrameAutosaveName("ModAVD-FlutterUI")
        window.makeFirstResponder(view.view)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        super.applicationDidFinishLaunching(notification)
    }

    @objc func forwardMenu(_ sender: NSMenuItem) {
        guard let key = sender.representedObject as? String, host?.attachedSheet == nil else { return }
        bridge?.dispatchShortcut(key)
    }

    override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }
}

func mainMenu() -> NSMenu {
    let menu = NSMenu()
    let zh = Bundle.main.preferredLocalizations.first?.hasPrefix("zh") == true
    func submenu(_ title: String) -> NSMenu {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let sub = NSMenu(title: title)
        menu.addItem(item)
        item.submenu = sub
        return sub
    }
    let app = submenu("ModAVD")
    app.addItem(withTitle: zh ? "隐藏 ModAVD" : "Hide ModAVD", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
    app.addItem(withTitle: zh ? "退出 ModAVD" : "Quit ModAVD", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    let file = submenu(zh ? "文件" : "File")
    for (key, title) in [("o", zh ? "选择工作区…" : "Choose Workspace…"),
                         ("n", zh ? "创建实例…" : "Create Instance…"),
                         ("r", zh ? "刷新" : "Refresh")] {
        let item = file.addItem(withTitle: title, action: #selector(AppDelegate.forwardMenu(_:)), keyEquivalent: key)
        item.target = NSApp.delegate
        item.representedObject = key
    }
    let edit = submenu(zh ? "编辑" : "Edit")
    edit.addItem(withTitle: zh ? "撤销" : "Undo", action: Selector(("undo:")), keyEquivalent: "z")
    edit.addItem(withTitle: zh ? "重做" : "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
    edit.addItem(.separator())
    edit.addItem(withTitle: zh ? "剪切" : "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
    edit.addItem(withTitle: zh ? "复制" : "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
    edit.addItem(withTitle: zh ? "粘贴" : "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
    edit.addItem(withTitle: zh ? "全选" : "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
    let windows = submenu(zh ? "窗口" : "Window")
    windows.addItem(withTitle: zh ? "最小化" : "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
    windows.addItem(withTitle: zh ? "关闭" : "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    NSApp.windowsMenu = windows
    return menu
}

umask(0o077)
let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.setActivationPolicy(.regular)
application.mainMenu = mainMenu()
delegate.applicationMenu = application.mainMenu
application.run()
