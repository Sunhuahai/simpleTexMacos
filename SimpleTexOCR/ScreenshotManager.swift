import Cocoa
import CoreGraphics

import Cocoa
import CoreGraphics

class ScreenshotManager {
    static let shared = ScreenshotManager()
    
    private var eventMonitor: Any?
    
    private init() {}
    
    // 可配置的快捷键
    var shortcutKey: String = "Q"
    var shortcutModifiers: NSEvent.ModifierFlags = [.control, .option, .command]
    
    // 启动快捷键监听
    func startMonitoring() {
        // 移除旧的监听器
        stopMonitoring()
        
        print("🎯 开始监听全局快捷键: \(getShortcutDescription())")
        
        // 监听全局按键事件
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return }
            
            if self.isShortcutKey(event: event) {
                print("⌨️  快捷键触发!")
                self.captureAndProcess { result in
                    switch result {
                    case .success(let latex):
                        print("✅ 识别成功: \(latex)")
                    case .failure(let error):
                        print("❌ 识别失败: \(error)")
                    }
                }
            }
        }
        
        // 注意：全局监听需要辅助功能权限
        checkAccessibilityPermission()
    }
    
    // 停止监听
    func stopMonitoring() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
            print("🛑 停止监听快捷键")
        }
    }
    
    // 检查辅助功能权限
    private func checkAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let accessEnabled = AXIsProcessTrustedWithOptions(options as CFDictionary)
        
        if !accessEnabled {
            print("⚠️  需要辅助功能权限才能使用全局快捷键")
            print("   请在 系统偏好设置 > 安全性与隐私 > 隐私 > 辅助功能 中授权")
        } else {
            print("✅ 已获得辅助功能权限")
        }
    }
    
    func captureAndProcess(completion: @escaping (Result<String, Error>) -> Void) {
        showSimpleScreenshotSelection { [weak self] rect in
            guard let self = self, let captureRect = rect else {
                completion(.failure(ScreenshotError.userCancelled))
                return
            }
            
            // 捕获屏幕截图
            guard let screenshot = self.captureScreen(rect: captureRect) else {
                completion(.failure(ScreenshotError.captureFailed))
                return
            }
            
            // 调用API进行识别
            self.processImage(screenshot, completion: completion)
        }
    }
    
    private func showSimpleScreenshotSelection(completion: @escaping (NSRect?) -> Void) {
        let overlayWindow = SimpleScreenshotOverlayWindow()
        overlayWindow.show { rect in
            completion(rect)
        }
    }
    
    private func captureScreen(rect: NSRect) -> NSImage? {
        print("\n========== 截图调试信息 ==========")
        print("📍 输入的选择框 rect: \(rect)")
        
        guard let screen = NSScreen.main else {
            print("❌ 无法获取主屏幕")
            return nil
        }
        
        let screenFrame = screen.frame
        let scale = screen.backingScaleFactor
        
        print("🖥️  屏幕信息:")
        print("   - screenFrame: \(screenFrame)")
        print("   - backingScaleFactor: \(scale)")
        
        // Y 轴翻转：从 NSScreen 坐标系（左下角原点）转换到 CoreGraphics 坐标系（左上角原点）
        let flippedY = screenFrame.height - rect.origin.y - rect.height
        
        // CGDisplayCreateImage 的 rect 参数使用点坐标，不是像素坐标
        let captureRect = CGRect(
            x: rect.origin.x,
            y: flippedY,
            width: rect.width,
            height: rect.height
        )
        
        print("🔄 坐标转换:")
        print("   - captureRect (点坐标): \(captureRect)")
        
        let displayID = CGMainDisplayID()
        
        guard let cgImage = CGDisplayCreateImage(displayID, rect: captureRect) else {
            print("❌ CGDisplayCreateImage 失败")
            return nil
        }
        
        print("🖼️  捕获的图像: \(cgImage.width) x \(cgImage.height) 像素")
        print("================================\n")
        
        return NSImage(cgImage: cgImage, size: rect.size)
    }
    
    private func processImage(_ image: NSImage, completion: @escaping (Result<String, Error>) -> Void) {
        // 将NSImage转换为Data
        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            completion(.failure(ScreenshotError.imageConversionFailed))
            return
        }
        
        // 调用SimpleTex API
        SimpleTexAPI.shared.recognizeFormula(imageData: pngData) { result in
            switch result {
            case .success(let latex):
                // 复制到剪贴板
                NSPasteboard.general.clearContents()
                NSPasteboard.general.writeObjects([latex as NSString])
                completion(.success(latex))
                
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }
    
    // 检查快捷键是否匹配（只保留这一个版本）
    func isShortcutKey(event: NSEvent) -> Bool {
        guard let characters = event.charactersIgnoringModifiers?.uppercased() else {
            return false
        }
        
        let keyMatches = characters == shortcutKey.uppercased()
        
        // 检查修饰键（需要精确匹配）
        let eventModifiers = event.modifierFlags.intersection([.control, .option, .command, .shift])
        let modifiersMatch = eventModifiers == shortcutModifiers
        
        let matches = keyMatches && modifiersMatch
        
        // 调试信息
        if keyMatches {
            print("   按键匹配: \(characters)")
            print("   期望修饰键: \(shortcutModifiers)")
            print("   实际修饰键: \(eventModifiers)")
            print("   修饰键匹配: \(modifiersMatch)")
        }
        
        return matches
    }
    
    // 获取当前快捷键描述
    func getShortcutDescription() -> String {
        var modifiers = ""
        if shortcutModifiers.contains(.control) {
            modifiers += "⌃"
        }
        if shortcutModifiers.contains(.option) {
            modifiers += "⌥"
        }
        if shortcutModifiers.contains(.command) {
            modifiers += "⌘"
        }
        if shortcutModifiers.contains(.shift) {
            modifiers += "⇧"
        }
        
        return "\(modifiers)\(shortcutKey)"
    }
}

// ... 其他类（SimpleScreenshotOverlayWindow 等）保持不变
// 截图选择窗口
class SimpleScreenshotOverlayWindow: NSWindow {
    private var selectionRect: NSRect?
    private var isSelecting = false
    private var startPoint: NSPoint?
    private var completion: ((NSRect?) -> Void)?
    
    override init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        super.init(contentRect: contentRect, styleMask: .borderless, backing: backingStoreType, defer: flag)
        
        self.backgroundColor = .clear
        self.isOpaque = false
        self.level = .screenSaver
        self.ignoresMouseEvents = false
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        
        let contentView = SimpleScreenshotOverlayView()
        contentView.mouseDownHandler = { [weak self] point in
            self?.startSelection(at: point)
        }
        contentView.mouseDraggedHandler = { [weak self] point in
            self?.updateSelection(to: point)
        }
        contentView.mouseUpHandler = { [weak self] point in
            self?.finishSelection(at: point)
        }
        
        self.contentView = contentView
    }
    
    func show(completion: @escaping (NSRect?) -> Void) {
        self.completion = completion
        self.setFrame(NSScreen.main!.frame, display: true)
        self.orderFront(nil)
    }
    
    private func startSelection(at point: NSPoint) {
        print("\n🖱️  开始选择:")
        print("   - point (window): \(point)")
        print("   - window frame: \(self.frame)")
        
        isSelecting = true
        startPoint = point
        selectionRect = NSRect(origin: point, size: .zero)
        (contentView as? SimpleScreenshotOverlayView)?.selectionRect = selectionRect
    }

    private func updateSelection(to point: NSPoint) {
        guard isSelecting, let startPoint = startPoint else { return }
        
        let origin = NSPoint(
            x: min(startPoint.x, point.x),
            y: min(startPoint.y, point.y)
        )
        let size = NSSize(
            width: abs(startPoint.x - point.x),
            height: abs(startPoint.y - point.y)
        )
        
        selectionRect = NSRect(origin: origin, size: size)
        (contentView as? SimpleScreenshotOverlayView)?.selectionRect = selectionRect
    }

    private func finishSelection(at point: NSPoint) {
        guard isSelecting else { return }
        
        updateSelection(to: point)
        isSelecting = false
        
        print("\n✋ 完成选择:")
        print("   - endpoint (window): \(point)")
        if let rect = selectionRect {
            print("   - selectionRect: \(rect)")
            print("   - 选择框在窗口坐标系中")
        }
        
        // 确保选择区域足够大
        if let rect = selectionRect, rect.width > 10 && rect.height > 10 {
            orderOut(nil)
            completion?(rect)
        } else {
            print("   ⚠️ 选择区域太小或无效")
            orderOut(nil)
            completion?(nil)
        }
    }
    
    override func cancelOperation(_ sender: Any?) {
        orderOut(nil)
        completion?(nil)
    }
}

class SimpleScreenshotOverlayView: NSView {
    var selectionRect: NSRect? {
            didSet {
                // 使用异步更新避免布局递归
                DispatchQueue.main.async { [weak self] in
                    self?.needsDisplay = true
                }
            }
        }
    
    var mouseDownHandler: ((NSPoint) -> Void)?
    var mouseDraggedHandler: ((NSPoint) -> Void)?
    var mouseUpHandler: ((NSPoint) -> Void)?
    
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        
        // 绘制半透明遮罩
        NSColor.black.withAlphaComponent(0.3).setFill()
        bounds.fill()
        
        // 绘制选择区域（无边框，只有填充）
        if let rect = selectionRect {
            NSColor.clear.setFill()
            
            let path = NSBezierPath(rect: rect)
            path.fill()
            
            // 绘制简单的选择框
            NSColor.systemBlue.setStroke()
            path.lineWidth = 2
            path.stroke()
        }
    }
    
    override func mouseDown(with event: NSEvent) {
        let locationInWindow = event.locationInWindow
        let location = convert(locationInWindow, from: nil)
        
        print("\n🖱️  mouseDown:")
        print("   - locationInWindow: \(locationInWindow)")
        print("   - location in view: \(location)")
        print("   - window.frame: \(window?.frame ?? .zero)")
        
        mouseDownHandler?(location)
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        let locationInWindow = event.locationInWindow
        let location = convert(locationInWindow, from: nil)
        mouseDraggedHandler?(location)
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        let locationInWindow = event.locationInWindow
        let location = convert(locationInWindow, from: nil)
        
        print("\n🖱️  mouseUp:")
        print("   - locationInWindow: \(locationInWindow)")
        print("   - location in view: \(location)")
        
        mouseUpHandler?(location)
        needsDisplay = true
    }
    
}

enum ScreenshotError: Error, LocalizedError {
    case userCancelled
    case captureFailed
    case imageConversionFailed
    case apiError(String)
    
    var errorDescription: String? {
        switch self {
        case .userCancelled:
            return "用户取消了截图"
        case .captureFailed:
            return "截图失败"
        case .imageConversionFailed:
            return "图像转换失败"
        case .apiError(let message):
            return "API错误: \(message)"
        }
    }
}
