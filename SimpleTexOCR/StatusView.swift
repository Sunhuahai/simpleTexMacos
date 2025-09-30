import SwiftUI

struct StatusView: View {
    @State private var isProcessing = false
    @State private var lastResult: String = ""
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var alertTitle = "提示"
    @State private var isSuccess = true
    
    var body: some View {
        VStack(spacing: 16) {
            // 应用图标和标题
            Image(systemName: "text.viewfinder")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)
            
            Text("SimpleTex OCR")
                .font(.title2.bold())
            
            Text("数学公式识别工具")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Divider()
            
            // 状态信息
            if isProcessing {
                VStack(spacing: 8) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle())
                    Text("正在识别公式...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else {
                VStack(spacing: 12) {
                    Button(action: takeScreenshot) {
                        HStack {
                            Image(systemName: "camera")
                            Text("截图识别")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    
                    Text("快捷键: ⌃⌥⌘Q")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // 最近的结果
            if !lastResult.isEmpty {
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    Text("最近识别结果:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(lastResult)
                        .font(.system(.body, design: .monospaced))
                        .padding(8)
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(6)
                        .textSelection(.enabled)
                        .frame(maxHeight: 60)
                }
            }
            
            // 设置按钮
            HStack {
                Button(action: showPreferences) {
                    Image(systemName: "gear")
                    Text("设置")
                }
                .buttonStyle(.plain)
                
                Spacer()
                
                Button(action: quitApp) {
                    Text("退出")
                }
                .buttonStyle(.plain)
            }
            .font(.caption)
        }
        .padding(16)
        .frame(width: 280)
        .alert(alertTitle, isPresented: $showAlert) {
            Button("确定", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }
    
    private func takeScreenshot() {
        isProcessing = true
        
        ScreenshotManager.shared.captureAndProcess { result in
            DispatchQueue.main.async {
                isProcessing = false
                
                switch result {
                case .success(let latex):
                    lastResult = latex
                    showAlert(title: "识别成功", message: "公式已复制到剪贴板", isSuccess: true)
                    print("识别结果: \(latex)")
                    
                case .failure(let error):
                    let errorDetails = getDetailedErrorMessage(error)
                    showAlert(title: "识别失败", message: errorDetails, isSuccess: false)
                    print("识别失败: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func getDetailedErrorMessage(_ error: Error) -> String {
        if let apiError = error as? APIError {
            switch apiError {
            case .noAPIKey:
                return "未设置API密钥。请在设置中配置您的SimpleTex API密钥。"
            case .noData:
                return "API无响应数据。请检查网络连接。"
            case .invalidResponse:
                return "API响应格式错误。可能是API版本变更或服务器问题。"
            case .emptyImage:
                return "图像为空或无法识别公式。请确保截图包含清晰的数学公式。"
            case .apiMessage(let message):
                return "API错误: \(message)"
            }
        } else {
            return "发生未知错误: \(error.localizedDescription)"
        }
    }
    
    private func showAlert(title: String, message: String, isSuccess: Bool) {
        alertTitle = title
        alertMessage = message
        self.isSuccess = isSuccess
        showAlert = true
    }
    
    private func showPreferences() {
        // 通过通知中心通知AppDelegate显示设置窗口
        NotificationCenter.default.post(name: .showPreferences, object: nil)
    }
    
    private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

// 自定义通知名称
extension Notification.Name {
    static let showPreferences = Notification.Name("showPreferences")
}

struct StatusView_Previews: PreviewProvider {
    static var previews: some View {
        StatusView()
    }
}