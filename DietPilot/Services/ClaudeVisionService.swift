//
//  ClaudeVisionService.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import UIKit
import Foundation

// MARK: - 识别结果

struct FoodRecognitionResult: Codable {
    let foodName: String
    let calories: Double
    let protein: Double
    let fat: Double
    let carbohydrate: Double
    let confidence: Double   // 0.0 - 1.0
    let description: String  // 如"约一碗白米饭（200g）"
}

// MARK: - 错误类型

enum VisionServiceError: LocalizedError {
    case noAPIKey
    case imageEncodingFailed
    case networkError(Error)
    case invalidResponse
    case parseError(String)
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "未配置 Claude API Key，请前往「我的」→「API 设置」中填写。"
        case .imageEncodingFailed:
            return "图片处理失败，请重试。"
        case .networkError(let e):
            return "网络请求失败：\(e.localizedDescription)"
        case .invalidResponse:
            return "服务器返回了无效响应。"
        case .parseError(let raw):
            return "无法解析识别结果：\(raw.prefix(200))"
        case .apiError(let msg):
            return "API 错误：\(msg)"
        }
    }
}

// MARK: - Claude Vision 服务

actor ClaudeVisionService {

    static let shared = ClaudeVisionService()
    private init() {}

    private let apiEndpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    private let model = "claude-opus-4-5"
    private let maxImageSide: CGFloat = 1024
    private let imageQuality: CGFloat = 0.8
    private let timeoutSeconds: TimeInterval = 30

    // MARK: - 公开方法

    func recognize(image: UIImage) async throws -> FoodRecognitionResult {
        let apiKey = apiKeyFromStorage()
        guard !apiKey.isEmpty else { throw VisionServiceError.noAPIKey }

        let base64 = try encodeImage(image)
        let requestBody = buildRequestBody(base64: base64)
        let data = try await performRequest(body: requestBody, apiKey: apiKey)
        return try parseResponse(data: data)
    }

    // MARK: - API Key 存储

    nonisolated func apiKeyFromStorage() -> String {
        UserDefaults.standard.string(forKey: "claude_api_key") ?? ""
    }

    nonisolated func saveAPIKey(_ key: String) {
        UserDefaults.standard.set(key, forKey: "claude_api_key")
    }

    nonisolated func hasAPIKey() -> Bool {
        let key = UserDefaults.standard.string(forKey: "claude_api_key") ?? ""
        return !key.isEmpty
    }

    // MARK: - 图片编码（压缩 + base64）

    private func encodeImage(_ image: UIImage) throws -> String {
        let resized = resizeImage(image, maxSide: maxImageSide)
        guard let jpegData = resized.jpegData(compressionQuality: imageQuality) else {
            throw VisionServiceError.imageEncodingFailed
        }
        return jpegData.base64EncodedString()
    }

    private func resizeImage(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let size = image.size
        let maxDimension = max(size.width, size.height)
        guard maxDimension > maxSide else { return image }

        let scale = maxSide / maxDimension
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    // MARK: - 构造请求体

    private func buildRequestBody(base64: String) -> [String: Any] {
        let systemPrompt = """
        你是一位专业营养师。用户会发给你一张食物图片，请识别图中的食物并估算其营养成分。

        请严格只输出以下 JSON 格式，不要有任何额外文字或 markdown：
        {
          "foodName": "食物名称（中文）",
          "calories": 热量数值（kcal，纯数字）,
          "protein": 蛋白质克数（纯数字）,
          "fat": 脂肪克数（纯数字）,
          "carbohydrate": 碳水化合物克数（纯数字）,
          "confidence": 识别置信度（0到1之间的小数）,
          "description": "简短描述，包含估算依据，如'约一碗白米饭（200g）'"
        }

        如果图片中有多种食物，请将所有食物合并计算总热量并在foodName中列出主要食物。
        如果图片不清晰或不是食物，请将 confidence 设为 0.1 以下，foodName 设为"无法识别"。
        """

        return [
            "model": model,
            "max_tokens": 512,
            "system": systemPrompt,
            "messages": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "image",
                            "source": [
                                "type": "base64",
                                "media_type": "image/jpeg",
                                "data": base64
                            ]
                        ],
                        [
                            "type": "text",
                            "text": "请识别这张图片中的食物并估算营养成分。"
                        ]
                    ]
                ]
            ]
        ]
    }

    // MARK: - 执行网络请求

    private func performRequest(body: [String: Any], apiKey: String) async throws -> Data {
        var request = URLRequest(url: apiEndpoint, timeoutInterval: timeoutSeconds)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            throw VisionServiceError.imageEncodingFailed
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse,
               !(200...299).contains(httpResponse.statusCode) {
                // 尝试解析 API 错误消息
                if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let errorObj = errorJson["error"] as? [String: Any],
                   let message = errorObj["message"] as? String {
                    throw VisionServiceError.apiError(message)
                }
                throw VisionServiceError.invalidResponse
            }
            return data
        } catch let error as VisionServiceError {
            throw error
        } catch {
            throw VisionServiceError.networkError(error)
        }
    }

    // MARK: - 解析响应

    private func parseResponse(data: Data) throws -> FoodRecognitionResult {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]],
              let firstBlock = content.first,
              let text = firstBlock["text"] as? String else {
            throw VisionServiceError.invalidResponse
        }

        // 从文本中提取 JSON（防止模型偶尔多输出文字）
        let jsonString = extractJSON(from: text)
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw VisionServiceError.parseError(text)
        }

        do {
            let decoder = JSONDecoder()
            return try decoder.decode(FoodRecognitionResult.self, from: jsonData)
        } catch {
            throw VisionServiceError.parseError(text)
        }
    }

    private func extractJSON(from text: String) -> String {
        // 找到第一个 { 到最后一个 } 之间的内容
        guard let start = text.firstIndex(of: "{"),
              let end = text.lastIndex(of: "}") else {
            return text
        }
        return String(text[start...end])
    }
}
