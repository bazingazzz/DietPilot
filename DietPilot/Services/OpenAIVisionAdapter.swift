//
//  OpenAIVisionAdapter.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import UIKit
import Foundation

/// OpenAI GPT-4 Vision API 适配器
actor OpenAIVisionAdapter: VisionServiceProtocol {

    let provider: APIProvider = .openai
    private let config: APIConfiguration

    private let maxImageSide: CGFloat = 2048
    private let imageQuality: CGFloat = 0.85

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
        let testBody: [String: Any] = [
            "model": config.model,
            "messages": [
                ["role": "user", "content": "test"]
            ],
            "max_tokens": 5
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
        let prompt = """
        你是一位专业营养师。请识别图中的食物，估算重量和营养成分。

        严格按照以下 JSON 格式输出，不要有任何额外文字：
        {
          "foodName": "食物名称（中文）",
          "estimatedWeight": 估算重量（克，数字）,
          "calories": 该份量总热量（kcal，数字）,
          "protein": 该份量总蛋白质（g，数字）,
          "fat": 该份量总脂肪（g，数字）,
          "carbohydrate": 该份量总碳水（g，数字）,
          "confidence": 置信度（0-1）,
          "description": "份量说明和识别依据"
        }
        重量参照：标准饭碗一碗米饭约150-200g，中盘菜约200-350g。营养数据参考中国食物成分表。
        """

        return [
            "model": config.model,
            "messages": [
                [
                    "role": "user",
                    "content": [
                        [
                            "type": "text",
                            "text": prompt
                        ],
                        [
                            "type": "image_url",
                            "image_url": [
                                "url": "data:image/jpeg;base64,\(base64)"
                            ]
                        ]
                    ]
                ]
            ],
            "max_tokens": 500
        ]
    }

    // MARK: - Network Request

    private func performRequest(body: [String: Any]) async throws -> Data {
        let endpoint = URL(string: "\(config.baseURL)/chat/completions")!
        var request = URLRequest(url: endpoint, timeoutInterval: config.timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")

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
                   let error = errorJson["error"] as? [String: Any],
                   let message = error["message"] as? String {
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
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw VisionServiceError.invalidResponse
        }

        let jsonString = extractJSON(from: content)
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw VisionServiceError.parseError(content)
        }

        do {
            let decoder = JSONDecoder()
            return try decoder.decode(FoodRecognitionResult.self, from: jsonData)
        } catch {
            throw VisionServiceError.parseError(content)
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
