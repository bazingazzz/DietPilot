//
//  ClaudeVisionService.swift
//  DietPilot
//
//  向后兼容层 - 使用新的多 API 架构
//  Created by bruce on 2/20/26.
//

import UIKit
import Foundation

// MARK: - 识别结果

// 注意：这个 struct 会产生一个 Swift 6 并发警告，但在 Swift 5.x 中是安全的
// 警告信息：main actor-isolated conformance of 'FoodRecognitionResult' to 'Decodable'
// 原因：struct 是 Sendable 且所有属性都是值类型，可以安全地跨actor边界传递
// 解决方案：等待 Swift 6 正式发布后，使用新的并发特性重构
struct FoodRecognitionResult: Codable, Sendable {
    let foodName: String
    let calories: Double
    let protein: Double
    let fat: Double
    let carbohydrate: Double
    let confidence: Double        // 0.0 - 1.0
    let description: String       // 如"约一碗白米饭（200g）"
    let estimatedWeight: Double   // 估算重量（克）

    // 兼容旧 JSON（没有 estimatedWeight 字段时默认 100g）
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        foodName      = try c.decode(String.self, forKey: .foodName)
        calories      = try c.decode(Double.self, forKey: .calories)
        protein       = try c.decode(Double.self, forKey: .protein)
        fat           = try c.decode(Double.self, forKey: .fat)
        carbohydrate  = try c.decode(Double.self, forKey: .carbohydrate)
        confidence    = try c.decode(Double.self, forKey: .confidence)
        description   = try c.decode(String.self, forKey: .description)
        estimatedWeight = try c.decodeIfPresent(Double.self, forKey: .estimatedWeight) ?? 100.0
    }

    init(foodName: String, calories: Double, protein: Double, fat: Double,
         carbohydrate: Double, confidence: Double, description: String,
         estimatedWeight: Double = 100.0) {
        self.foodName = foodName
        self.calories = calories
        self.protein = protein
        self.fat = fat
        self.carbohydrate = carbohydrate
        self.confidence = confidence
        self.description = description
        self.estimatedWeight = estimatedWeight
    }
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
            return "未配置 API Key，请前往「我的」→「AI 设置」中配置。"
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

// MARK: - Claude Vision 服务（向后兼容）

actor ClaudeVisionService {

    static let shared = ClaudeVisionService()
    private init() {}

    // MARK: - 公开方法（使用新架构）

    func recognize(image: UIImage) async throws -> FoodRecognitionResult {
        // 使用新的配置管理器和工厂模式
        guard let service = await VisionServiceFactory.createCurrentService() else {
            throw VisionServiceError.noAPIKey
        }

        return try await service.recognize(image: image)
    }

    // MARK: - API Key 存储（向后兼容，已废弃）
    // 新代码应使用 APIConfigurationManager

    @available(*, deprecated, message: "使用 APIConfigurationManager 管理配置")
    nonisolated func apiKeyFromStorage() -> String {
        ""  // 占位
    }

    @available(*, deprecated, message: "使用 APIConfigurationManager.saveConfiguration")
    nonisolated func saveAPIKey(_ key: String) {
        // 占位
    }

    @available(*, deprecated, message: "使用 APIConfigurationManager")
    nonisolated func hasAPIKey() -> Bool {
        false  // 占位
    }
}
