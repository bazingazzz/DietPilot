//
//  OllamaVisionAdapter.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import UIKit
import Foundation

/// Ollama 本地部署模型适配器（如 LLaVA）
actor OllamaVisionAdapter: VisionServiceProtocol {

    let provider: APIProvider = .ollama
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
        let testURL = URL(string: "\(config.baseURL)/tags")!
        let (_, response) = try await URLSession.shared.data(from: testURL)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            return false
        }
        return true
    }

    private func encodeImage(_ image: UIImage) throws -> String {
        guard let jpegData = image.jpegData(compressionQuality: 0.8) else {
            throw VisionServiceError.imageEncodingFailed
        }
        return jpegData.base64EncodedString()
    }

    private func buildRequestBody(base64: String) -> [String: Any] {
        let prompt = """
        识别图中的食物，估算重量和营养素，只返回 JSON：
        {"foodName": "食物名称", "estimatedWeight": 克数, "calories": 总热量, "protein": 总蛋白质g, "fat": 总脂肪g, "carbohydrate": 总碳水g, "confidence": 0.8, "description": "份量说明"}
        """

        return [
            "model": config.model,
            "prompt": prompt,
            "images": [base64],
            "stream": false
        ]
    }

    private func performRequest(body: [String: Any]) async throws -> Data {
        let endpoint = URL(string: "\(config.baseURL)/generate")!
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
              let response = json["response"] as? String else {
            throw VisionServiceError.invalidResponse
        }

        let jsonString = extractJSON(from: response)
        guard let jsonData = jsonString.data(using: .utf8) else {
            throw VisionServiceError.parseError(response)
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

/// 自定义 API 适配器（兼容 OpenAI 格式）
actor CustomVisionAdapter: VisionServiceProtocol {

    let provider: APIProvider = .custom
    private let config: APIConfiguration

    init(config: APIConfiguration) {
        self.config = config
    }

    func recognize(image: UIImage) async throws -> FoodRecognitionResult {
        // 使用 OpenAI 兼容格式
        let adapter = OpenAIVisionAdapter(config: config)
        return try await adapter.recognize(image: image)
    }

    func testConnection() async throws -> Bool {
        guard let url = URL(string: config.baseURL) else {
            return false
        }
        let (_, response) = try await URLSession.shared.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            return false
        }
        return true
    }
}
