//
//  GeminiVisionAdapter.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import UIKit
import Foundation

/// Google Gemini Vision API 适配器
actor GeminiVisionAdapter: VisionServiceProtocol {

    let provider: APIProvider = .gemini
    private let config: APIConfiguration

    init(config: APIConfiguration) {
        self.config = config
    }

    func recognize(image: UIImage) async throws -> FoodRecognitionResult {
        let base64 = try encodeImage(image)
        let requestBody = buildRequestBody(base64: base64)
        let data = try await performRequest(body: requestBody)
        return try parseResponse(data: data)
    }

    func testConnection() async throws -> Bool {
        return true  // 简化实现
    }

    private func encodeImage(_ image: UIImage) throws -> String {
        guard let jpegData = image.jpegData(compressionQuality: 0.8) else {
            throw VisionServiceError.imageEncodingFailed
        }
        return jpegData.base64EncodedString()
    }

    private func buildRequestBody(base64: String) -> [String: Any] {
        let prompt = """
        识别图中食物，估算重量和营养信息，只返回 JSON：
        {"foodName": "中文名", "estimatedWeight": 克数, "calories": 总热量kcal, "protein": 总蛋白质g, "fat": 总脂肪g, "carbohydrate": 总碳水g, "confidence": 0.0-1.0, "description": "份量说明"}
        重量参照：标准饭碗一碗米饭约150-200g，中盘菜约200-350g。营养数据参考中国食物成分表，按估算重量计算总量。
        """

        return [
            "contents": [
                [
                    "parts": [
                        ["text": prompt],
                        [
                            "inline_data": [
                                "mime_type": "image/jpeg",
                                "data": base64
                            ]
                        ]
                    ]
                ]
            ]
        ]
    }

    private func performRequest(body: [String: Any]) async throws -> Data {
        let endpoint = URL(string: "\(config.baseURL)/models/\(config.model):generateContent?key=\(config.apiKey)")!
        var request = URLRequest(url: endpoint, timeoutInterval: config.timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw VisionServiceError.invalidResponse
        }
        return data
    }

    private nonisolated func parseResponse(data: Data) throws -> FoodRecognitionResult {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let firstCandidate = candidates.first,
              let content = firstCandidate["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let firstPart = parts.first,
              let text = firstPart["text"] as? String else {
            throw VisionServiceError.invalidResponse
        }

        let jsonString = extractJSON(from: text)
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw VisionServiceError.parseError(text)
        }

        return try JSONDecoder().decode(FoodRecognitionResult.self, from: jsonData)
    }

    private nonisolated func extractJSON(from text: String) -> String {
        guard let start = text.firstIndex(of: "{"),
              let end = text.lastIndex(of: "}") else {
            return text
        }
        return String(text[start...end])
    }
}
