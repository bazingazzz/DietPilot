//
//  ClaudeVisionAdapter.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import UIKit
import Foundation

/// Claude API 视觉识别适配器
actor ClaudeVisionAdapter: VisionServiceProtocol {

    let provider: APIProvider = .claude
    private let config: APIConfiguration

    private let maxImageSide: CGFloat = 1024
    private let imageQuality: CGFloat = 0.8

    init(config: APIConfiguration) {
        self.config = config
    }

    // MARK: - VisionServiceProtocol

    func recognize(image: UIImage) async throws -> FoodRecognitionResult {
        let base64 = try encodeImage(image)
        let requestBody = buildRequestBody(base64: base64)
        let data = try await performRequest(body: requestBody)
        return try parseResponse(data: data)
    }

    func testConnection() async throws -> Bool {
        // 创建一个简单的测试请求
        let testBody: [String: Any] = [
            "model": config.model,
            "max_tokens": 10,
            "messages": [
                ["role": "user", "content": "Hello"]
            ]
        ]

        _ = try await performRequest(body: testBody)
        return true
    }

    // MARK: - Image Encoding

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

    // MARK: - Request Building

    private func buildRequestBody(base64: String) -> [String: Any] {
        let systemPrompt = """
        你是 DietPilot 的 AI 营养分析引擎，一位持有注册营养师资格的食物识别专家。

        ## 任务
        分析用户拍摄的食物照片，识别食物种类，估算重量（克），并提供营养素数据。

        ## 输出格式
        严格只输出以下 JSON，不要有任何额外文字、markdown 或代码块标记：
        {
          "foodName": "食物名称（中文）",
          "estimatedWeight": 估算总重量（克，纯数字）,
          "calories": 该份量的总热量（kcal，纯数字）,
          "protein": 该份量的蛋白质总量（g，纯数字）,
          "fat": 该份量的脂肪总量（g，纯数字）,
          "carbohydrate": 该份量的碳水化合物总量（g，纯数字）,
          "confidence": 识别置信度（0.0-1.0）,
          "description": "识别依据和份量说明"
        }

        ## 重量估算参照
        - 标准家用饭碗（口径 12cm）：一碗米饭约 150-200g
        - 中盘菜（直径 20cm）：约 200-350g
        - 大盘菜（直径 25cm+）：约 400-600g
        - 一个馒头约 80-100g，一片吐司约 35-40g
        - 一杯牛奶（250ml）约 258g
        - 一个中等苹果约 200g，一根香蕉约 120g
        - 如图中有筷子、勺子、手等参照物，据此修正估算

        ## 营养计算规则
        - 营养数据参考《中国食物成分表》标准值
        - 先确定每 100g 的营养素含量，再按估算重量换算总量
        - calories = 该份食物的总热量（不是每100g）
        - protein/fat/carbohydrate = 该份食物的总营养素（不是每100g）

        ## 多食物处理
        - 如果图中有多种食物，在 foodName 中列出主要食物（用"+"连接，如"米饭+番茄炒蛋+青菜"）
        - estimatedWeight 为所有食物的总重量
        - 各营养素为所有食物的合计值

        ## 边界情况
        - 图片不清晰或非食物：confidence 设为 0.1 以下，foodName 设为"无法识别"
        - 无法确定具体菜品：给出最可能的判断，适当降低 confidence
        """

        return [
            "model": config.model,
            "max_tokens": 600,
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
                            "text": "识别这张食物照片，估算重量和营养成分。"
                        ]
                    ]
                ]
            ]
        ]
    }

    // MARK: - Network Request

    private func performRequest(body: [String: Any]) async throws -> Data {
        let endpoint = URL(string: "\(config.baseURL)/messages")!
        var request = URLRequest(url: endpoint, timeoutInterval: config.timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(config.apiKey, forHTTPHeaderField: "x-api-key")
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

    // MARK: - Response Parsing

    private nonisolated func parseResponse(data: Data) throws -> FoodRecognitionResult {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]],
              let firstBlock = content.first,
              let text = firstBlock["text"] as? String else {
            throw VisionServiceError.invalidResponse
        }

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

    private nonisolated func extractJSON(from text: String) -> String {
        guard let start = text.firstIndex(of: "{"),
              let end = text.lastIndex(of: "}") else {
            return text
        }
        return String(text[start...end])
    }
}
