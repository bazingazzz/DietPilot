//
//  VisionServiceProtocol.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import UIKit
import Foundation

/// 统一的视觉识别服务协议
protocol VisionServiceProtocol {
    /// 识别食物图片
    func recognize(image: UIImage) async throws -> FoodRecognitionResult

    /// 测试 API 连接
    func testConnection() async throws -> Bool

    /// 获取服务提供商
    var provider: APIProvider { get }
}

/// 视觉服务工厂
@MainActor
class VisionServiceFactory {

    static func createService(for config: APIConfiguration) -> VisionServiceProtocol {
        switch config.provider {
        case .appleIntelligence:
            return AppleIntelligenceAdapter(config: config)
        case .claude:
            return ClaudeVisionAdapter(config: config)
        case .openai:
            return OpenAIVisionAdapter(config: config)
        case .gemini:
            return GeminiVisionAdapter(config: config)
        case .ollama:
            return OllamaVisionAdapter(config: config)
        case .custom:
            return CustomVisionAdapter(config: config)
        }
    }

    /// 创建当前配置的服务
    static func createCurrentService() -> VisionServiceProtocol? {
        guard let config = APIConfigurationManager.shared.currentConfiguration else {
            return nil
        }
        return createService(for: config)
    }
}
