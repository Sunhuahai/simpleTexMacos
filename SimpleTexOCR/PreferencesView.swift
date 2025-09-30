import SwiftUI

struct PreferencesView: View {
    @AppStorage("SimpleTexAPIKey") private var apiKey = ""
    @AppStorage("ShortcutKey") private var shortcutKey = "Q"
    @AppStorage("UseControlModifier") private var useControl = true
    @AppStorage("UseOptionModifier") private var useOption = true
    @AppStorage("UseCommandModifier") private var useCommand = true
    @AppStorage("UseShiftModifier") private var useShift = false
    
    @State private var isTesting = false
    @State private var testResult: Bool?
    @State private var testMessage: String? = nil
    @State private var showAlert = false
    @State private var alertMessage = ""
    
    let availableKeys = ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M",
                        "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z",
                        "0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]
    
    var body: some View {
        VStack(spacing: 20) {
            // 标题
            HStack {
                Image(systemName: "gear")
                    .font(.title)
                Text("设置")
                    .font(.title.bold())
                Spacer()
            }
            
            Divider()
            
            // API密钥设置
            VStack(alignment: .leading, spacing: 8) {
                Text("SimpleTex API 密钥")
                    .font(.headline)
                
                SecureField("请输入您的API密钥", text: $apiKey)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(.body, design: .monospaced))
                
                HStack {
                    Button(action: testAPIKey) {
                        HStack {
                            if isTesting {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle())
                                    .controlSize(.small)
                            }
                            Text(isTesting ? "测试中..." : "测试连接")
                        }
                    }
                    .disabled(isTesting || apiKey.isEmpty)
                    
                    Spacer()
                    
                    if let testResult = testResult {
                        HStack {
                            Image(systemName: testResult ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundColor(testResult ? .green : .red)
                            Text(testResult ? "连接成功" : "连接失败")
                                .foregroundColor(testResult ? .green : .red)
                        }
                        .font(.caption)
                    }
                }
                
                if let message = testMessage {
                    Text(message)
                        .font(.caption)
                        .foregroundColor(testResult == true ? .green : .red)
                }
            }
            
            Divider()
            
            // 快捷键设置
            VStack(alignment: .leading, spacing: 12) {
                Text("快捷键设置")
                    .font(.headline)
                
                HStack {
                    Text("主键:")
                    Picker("", selection: $shortcutKey) {
                        ForEach(availableKeys, id: \.self) { key in
                            Text(key).tag(key)
                        }
                    }
                    .frame(width: 60)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("修饰键:")
                    
                    Toggle("Control (⌃)", isOn: $useControl)
                    Toggle("Option (⌥)", isOn: $useOption)
                    Toggle("Command (⌘)", isOn: $useCommand)
                    Toggle("Shift (⇧)", isOn: $useShift)
                }
                
                HStack {
                    Text("当前快捷键:")
                    Text(getCurrentShortcut())
                        .font(.system(.body, design: .monospaced))
                        .padding(4)
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(4)
                }
            }
            
            Divider()
            
            // 使用说明
            VStack(alignment: .leading, spacing: 12) {
                Text("使用说明")
                    .font(.headline)
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top) {
                        Text("1.")
                        Text("获取API密钥：访问 simpletex.cn 注册账号并获取API密钥")
                    }
                    
                    HStack(alignment: .top) {
                        Text("2.")
                        Text("使用快捷键截图：按下设置的快捷键组合")
                    }
                    
                    HStack(alignment: .top) {
                        Text("3.")
                        Text("选择识别区域：拖动选择要识别的公式区域")
                    }
                    
                    HStack(alignment: .top) {
                        Text("4.")
                        Text("获取识别结果：结果自动复制到剪贴板")
                    }
                }
                .font(.callout)
                .foregroundColor(.secondary)
            }
            
            Divider()
            
            // 快捷键说明
            VStack(alignment: .leading, spacing: 8) {
                Text("当前快捷键")
                    .font(.headline)
                
                HStack {
                    Text("截图识别:")
                    Spacer()
                    Text(getCurrentShortcut())
                        .font(.system(.body, design: .monospaced))
                        .padding(4)
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(4)
                }
            }
            
            Spacer()
            
            // 按钮
            HStack {
                Button("访问官网") {
                    if let url = URL(string: "https://simpletex.cn") {
                        NSWorkspace.shared.open(url)
                    }
                }
                
                Spacer()
                
                Button("关闭") {
                    closeWindow()
                }
                .keyboardShortcut(.escape)
            }
        }
        .padding(24)
        .frame(width: 450, height: 600)
        .alert("提示", isPresented: $showAlert) {
            Button("确定", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }
    
    private func testAPIKey() {
        guard !apiKey.isEmpty else {
            testResult = false
            testMessage = "请先输入API密钥"
            return
        }
        
        isTesting = true
        testResult = nil
        testMessage = nil
        
        SimpleTexAPI.shared.testAPIKey(apiKey) { success, message in
            DispatchQueue.main.async {
                isTesting = false
                testResult = success
                testMessage = message ?? (success ? "API密钥有效" : "API密钥无效")
                
                if !success && message == nil {
                    showAlert = true
                }
            }
        }
    }
    
    private func getCurrentShortcut() -> String {
        var modifiers = ""
        if useControl {
            modifiers += "⌃"
        }
        if useOption {
            modifiers += "⌥"
        }
        if useCommand {
            modifiers += "⌘"
        }
        if useShift {
            modifiers += "⇧"
        }
        
        return "\(modifiers)\(shortcutKey)"
    }
    
    private func closeWindow() {
        NSApplication.shared.keyWindow?.close()
    }
}

struct PreferencesView_Previews: PreviewProvider {
    static var previews: some View {
        PreferencesView()
    }
}