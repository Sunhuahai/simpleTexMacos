import Cocoa
import SwiftUI
import UserNotifications

@main
class AppDelegate: NSObject, NSApplicationDelegate {
    
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var preferencesWindow: NSWindow?
    
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        setupStatusBar()
        setupPopover()
        
        // 使用 ScreenshotManager 的快捷键监听
        ScreenshotManager.shared.startMonitoring()
        
        // 隐藏主窗口
        NSApp.setActivationPolicy(.accessory)
        
        // 请求通知权限
        requestNotificationPermission()
    }
    
    func applicationWillTerminate(_ aNotification: Notification) {
        // 停止监听
        ScreenshotManager.shared.stopMonitoring()
    }
    
    private func requestNotificationPermission() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, error in
            if granted {
                print("通知权限已获得")
            } else {
                print("通知权限未获得: \(error?.localizedDescription ?? "未知错误")")
            }
        }
    }
    
    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "text.viewfinder", accessibilityDescription: "SimpleTex OCR")
            button.action = #selector(togglePopover(_:))
        }
        
        // 创建右键菜单
        let menu = NSMenu()
        
        // 动态显示当前快捷键
        let shortcutDescription = ScreenshotManager.shared.getShortcutDescription()
        let screenshotItem = NSMenuItem(title: "截图识别 (\(shortcutDescription))", action: #selector(takeScreenshot), keyEquivalent: "")
        menu.addItem(screenshotItem)
        
        menu.addItem(NSMenuItem.separator())
        
        let preferencesItem = NSMenuItem(title: "设置...", action: #selector(showPreferences), keyEquivalent: "")
        menu.addItem(preferencesItem)
        
        menu.addItem(NSMenuItem.separator())
        
        let quitItem = NSMenuItem(title: "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        menu.addItem(quitItem)
        
        statusItem.menu = menu
    }
    
    private func setupPopover() {
        popover = NSPopover()
        popover.contentSize = NSSize(width: 300, height: 200)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: StatusView())
    }
    
    @objc private func togglePopover(_ sender: NSStatusBarButton) {
        if let button = statusItem.button {
            if popover.isShown {
                popover.performClose(sender)
            } else {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            }
        }
    }
    
    @objc private func takeScreenshot() {
        ScreenshotManager.shared.captureAndProcess { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let latex):
                    self.showNotification(title: "识别成功", message: "公式已复制到剪贴板")
                    print("识别结果: \(latex)")
                case .failure(let error):
                    self.showNotification(title: "识别失败", message: error.localizedDescription)
                    print("识别失败: \(error.localizedDescription)")
                }
            }
        }
    }
    
    @objc private func showPreferences() {
        if preferencesWindow == nil {
            let preferencesView = PreferencesView()
            preferencesWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            preferencesWindow?.center()
            preferencesWindow?.title = "SimpleTex OCR 设置"
            preferencesWindow?.contentView = NSHostingView(rootView: preferencesView)
            preferencesWindow?.isReleasedWhenClosed = false
            preferencesWindow?.delegate = self
        }
        
        preferencesWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    private func showNotification(title: String, message: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = message
        content.sound = UNNotificationSound.default
        
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("通知发送失败: \(error)")
            }
        }
    }
}

extension AppDelegate: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        if let window = notification.object as? NSWindow, window == preferencesWindow {
            preferencesWindow = nil
        }
    }
}
