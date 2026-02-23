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

/// Agent 服务协议 - 扩展 VisionServiceProtocol，添加智能建议生成能力
protocol AgentServiceProtocol: VisionServiceProtocol {
    /// 生成智能建议
    /// - Parameters:
    ///   - prompt: 建议生成的提示词
    ///   - context: 用户的完整 Context（健康数据、历史记录等）
    /// - Returns: AI 生成的建议文本
    func generateInsight(prompt: String, context: String) async throws -> String

    /// 生成历史摘要（用于 Context 压缩）
    /// - Parameter prompt: 摘要请求的提示词
    /// - Returns: 压缩后的摘要文本
    func summarize(prompt: String) async throws -> String

    /// 对话接口（辅助功能）
    /// - Parameters:
    ///   - prompt: 用户的问题或消息
    ///   - history: 对话历史（可选）
    /// - Returns: AI 的回复
    func chat(prompt: String, history: [ConversationMessage]) async throws -> String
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
