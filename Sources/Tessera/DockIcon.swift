import AppKit

/// Dock 图标的显示和隐藏。默认只在菜单栏；设置里打开后 Dock 和 ⌘Tab 里也有 Tessera，
/// 这时 Tessera 到最前面会占用屏幕顶上的菜单栏，所以配一个最小的主菜单。
@MainActor
final class DockIcon: NSObject {
    var onShowSettings: (() -> Void)?
    var onShowAbout: (() -> Void)?
    var onCheckForUpdates: (() -> Void)?

    /// 启动时用，App 跑起来之前就定好，免得图标闪一下。
    func applyAtLaunch(visible: Bool) {
        NSApp.setActivationPolicy(visible ? .regular : .accessory)
        rebuildMainMenu(visible: visible)
    }

    /// 在设置里打开或关掉时用，马上生效。
    func setVisible(_ visible: Bool) {
        let window = NSApp.windows.first { $0.isVisible && $0.styleMask.contains(.titled) }
        rebuildMainMenu(visible: visible)
        NSApp.setActivationPolicy(visible ? .regular : .accessory)
        // 从 Dock 里撤掉时，系统会把最前面让给别的 App，而且比这里晚一拍，设置窗口会被盖住。
        // 所以先让它浮在上面，等系统切完再放回普通层级、排到最前。
        guard let window else { return }
        window.level = .floating
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            window.level = .normal
            guard window.isVisible else { return }
            NSApp.activate()
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
        }
    }

    /// 不在 Dock 里时没有主菜单，和一直以来一样。
    func rebuildMainMenu(visible: Bool) {
        NSApp.mainMenu = visible ? makeMainMenu() : nil
    }

    private func makeMainMenu() -> NSMenu {
        let app = NSMenu(title: "Tessera")
        app.addItem(item("menu.about", #selector(showAbout), target: self))
        app.addItem(item("menu.checkForUpdates", #selector(checkForUpdates), target: self))
        app.addItem(.separator())
        app.addItem(item("menu.settings", #selector(showSettings), key: ",", target: self))
        app.addItem(.separator())
        app.addItem(item("menu.hide", #selector(NSApplication.hide(_:)), key: "h"))
        app.addItem(.separator())
        app.addItem(item("menu.quit", #selector(NSApplication.terminate(_:)), key: "q"))

        let window = NSMenu(title: L10n.text("menu.window"))
        window.addItem(item("menu.closeWindow", #selector(NSWindow.performClose(_:)), key: "w"))

        let main = NSMenu()
        for submenu in [app, window] {
            let holder = NSMenuItem()
            holder.submenu = submenu
            main.addItem(holder)
        }
        return main
    }

    private func item(_ title: String, _ action: Selector, key: String = "", target: AnyObject? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: L10n.text(title), action: action, keyEquivalent: key)
        item.target = target
        return item
    }

    @objc private func showSettings() { onShowSettings?() }
    @objc private func showAbout() { onShowAbout?() }
    @objc private func checkForUpdates() { onCheckForUpdates?() }
}
