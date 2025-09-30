import Foundation
import AppKit
import CoreGraphics

class SimpleTexAPI {
    static let shared = SimpleTexAPI()
    
    private let baseURL = "https://server.simpletex.cn"
    private let apiEndpoint = "/api/latex_ocr_turbo"
    
    private init() {}
    
    func recognizeFormula(imageData: Data, completion: @escaping (Result<String, Error>) -> Void) {
        // 从设置中获取API密钥
        let apiKey = UserDefaults.standard.string(forKey: "SimpleTexAPIKey") ?? ""
        
        guard !apiKey.isEmpty else {
            completion(.failure(APIError.noAPIKey))
            return
        }
        
        let url = URL(string: baseURL + apiEndpoint)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        // 使用 UAT 认证方式 - 将 token 放在 header 中
        request.setValue(apiKey, forHTTPHeaderField: "token")
        
        // 创建multipart/form-data请求体
        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        
        // 添加文件数据
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"screenshot.png\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/png\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n".data(using: .utf8)!)
        
        // 结束边界
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        // 执行API请求
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("网络错误: \(error)")
                completion(.failure(error))
                return
            }
            
            guard let data = data else {
                print("无响应数据")
                completion(.failure(APIError.noData))
                return
            }
            
            // 打印原始响应用于调试
            if let responseString = String(data: data, encoding: .utf8) {
                print("原始响应: \(responseString)")
            }
            
            do {
                // 尝试解析JSON
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    print("解析的JSON: \(json)")
                    
                    // 检查响应状态
                    if let status = json["status"] as? Bool {
                        if status {
                            // 成功响应
                            if let res = json["res"] as? [String: Any] {
                                if let latex = res["latex"] as? String {
                                    // 处理特殊情况：[EMPTY]表示图片为空
                                    if latex == "[EMPTY]" {
                                        print("图片为空")
                                        completion(.failure(APIError.emptyImage))
                                    } else {
                                        print("识别成功: \(latex)")
                                        completion(.success(latex))
                                    }
                                } else {
                                    print("响应中缺少latex字段")
                                    completion(.failure(APIError.invalidResponse))
                                }
                            } else {
                                print("响应中缺少res字段")
                                completion(.failure(APIError.invalidResponse))
                            }
                        } else {
                            // 失败响应 - 处理多种错误格式
                            if let errInfo = json["err_info"] as? [String: Any],
                               let errMsg = errInfo["err_msg"] as? String {
                                print("API错误 (新格式): \(errMsg)")
                                completion(.failure(APIError.apiMessage(errMsg)))
                            } else if let message = json["message"] as? String {
                                print("API错误 (旧格式): \(message)")
                                completion(.failure(APIError.apiMessage(message)))
                            } else {
                                print("API调用失败但无错误信息")
                                completion(.failure(APIError.invalidResponse))
                            }
                        }
                    } else {
                        print("响应中缺少status字段")
                        completion(.failure(APIError.invalidResponse))
                    }
                } else {
                    print("无法解析JSON响应")
                    if let responseString = String(data: data, encoding: .utf8) {
                        print("原始响应内容: \(responseString)")
                    }
                    completion(.failure(APIError.invalidResponse))
                }
            } catch {
                print("JSON解析错误: \(error)")
                if let responseString = String(data: data, encoding: .utf8) {
                    print("原始响应内容: \(responseString)")
                }
                completion(.failure(error))
            }
        }.resume()
    }
    
    func testAPIKey(_ apiKey: String, completion: @escaping (Bool, String?) -> Void) {
        // 创建一个小的测试图像（1x1像素）
        let testImage = NSImage(size: NSSize(width: 1, height: 1))
        testImage.lockFocus()
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: 1, height: 1).fill()
        testImage.unlockFocus()
        
        guard let tiffData = testImage.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            completion(false, "无法创建测试图像")
            return
        }
        
        let url = URL(string: baseURL + apiEndpoint)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        // 使用 UAT 认证方式
        request.setValue(apiKey, forHTTPHeaderField: "token")
        
        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"test.png\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/png\r\n\r\n".data(using: .utf8)!)
        body.append(pngData)
        body.append("\r\n".data(using: .utf8)!)
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("测试API网络错误: \(error)")
                completion(false, "网络错误: \(error.localizedDescription)")
                return
            }
            
            guard let data = data else {
                completion(false, "无响应数据")
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    print("测试API响应: \(json)")
                    
                    if let status = json["status"] as? Bool {
                        if status {
                            completion(true, "API密钥有效")
                        } else if let message = json["message"] as? String {
                            if message.contains("quota") || message.contains("limit") {
                                completion(true, "API密钥有效，但可能超出配额限制")
                            } else {
                                completion(false, "API错误: \(message)")
                            }
                        } else {
                            completion(false, "API响应格式错误")
                        }
                    } else {
                        completion(false, "无效的API响应")
                    }
                } else {
                    completion(false, "无法解析JSON响应")
                }
            } catch {
                completion(false, "JSON解析错误: \(error.localizedDescription)")
            }
        }.resume()
    }
}

enum APIError: Error, LocalizedError {
    case noAPIKey
    case noData
    case invalidResponse
    case emptyImage
    case apiMessage(String)
    
    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "未设置API密钥，请在设置中配置您的SimpleTex API密钥"
        case .noData:
            return "API无响应数据"
        case .invalidResponse:
            return "API响应格式错误，请检查API文档或联系技术支持"
        case .emptyImage:
            return "图像为空或无法识别公式"
        case .apiMessage(let message):
            return "API错误: \(message)"
        }
    }
}
