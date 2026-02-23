//
//  ErrorHandler.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation

/// 错误处理器 - 统一处理和降级策略
actor ErrorHandler {

    static let shared = ErrorHandler()

    // 错误计数器（用于降级决策）
    private var errorCounts: [APIProvider: Int] = [:]
    private var lastErrorTime: [APIProvider: Date] = [:]

    // 降级阈值
    private let maxErrorsBeforeFallback = 3
    private let errorResetInterval: TimeInterval = 300  // 5 分钟

    private init() {}

    // MARK: - Public Methods

    /// 处理 LLM 调用错误，返回是否应该降级
    func handleLLMError(
        provider: APIProvider,
        error: Error,
        operation: String
    ) async -> FallbackDecision {
        print("❌ \(provider.displayName) 错误 (\(operation)): \(error.localizedDescription)")

        // 记录错误
        incrementErrorCount(for: provider)

        // 判断错误类型
        let errorType = classifyError(error)

        // 根据错误类型和频率决定是否降级
        switch errorType {
        case .networkError:
            // 网络错误：立即降级到其他提供商
            return decideFallback(for: provider, immediate: true)

        case .authenticationError:
            // 认证错误：切换到其他提供商或使用本地 AI
            return .switchProvider(suggestFallbackProvider(for: provider))

        case .rateLimitError:
            // 速率限制：等待或切换提供商
            return decideFallback(for: provider, immediate: false)

        case .invalidResponseError:
            // 响应无效：重试或降级
            return decideFallback(for: provider, immediate: false)

        case .quotaExceededError:
            // 配额用尽：切换提供商
            return .switchProvider(suggestFallbackProvider(for: provider))

        case .unknownError:
            // 未知错误：记录并重试
            return decideFallback(for: provider, immediate: false)
        }
    }

    /// 获取用户友好的错误消息
    func getUserFriendlyMessage(for error: Error, provider: APIProvider) -> String {
        let errorType = classifyError(error)

        switch errorType {
        case .networkError:
            return "网络连接失败，请检查网络设置"

        case .authenticationError:
            return "\(provider.displayName) API Key 无效或已过期，请在设置中更新"

        case .rateLimitError:
            return "\(provider.displayName) 请求过于频繁，请稍后再试"

        case .invalidResponseError:
            return "AI 返回了无效的响应，请重试"

        case .quotaExceededError:
            return "\(provider.displayName) 配额已用尽，请考虑切换到其他 AI 提供商"

        case .unknownError:
            return "操作失败: \(error.localizedDescription)"
        }
    }

    /// 清除错误计数（手动或定时调用）
    func resetErrorCounts() {
        errorCounts.removeAll()
        lastErrorTime.removeAll()
        print("🔄 错误计数已重置")
    }

    // MARK: - Private Methods

    private func classifyError(_ error: Error) -> ErrorType {
        let errorDescription = error.localizedDescription.lowercased()

        // 网络错误
        if errorDescription.contains("network") ||
           errorDescription.contains("connection") ||
           errorDescription.contains("timeout") {
            return .networkError
        }

        // 认证错误
        if errorDescription.contains("unauthorized") ||
           errorDescription.contains("authentication") ||
           errorDescription.contains("api key") ||
           errorDescription.contains("401") {
            return .authenticationError
        }

        // 速率限制
        if errorDescription.contains("rate limit") ||
           errorDescription.contains("too many requests") ||
           errorDescription.contains("429") {
            return .rateLimitError
        }

        // 配额用尽
        if errorDescription.contains("quota") ||
           errorDescription.contains("limit exceeded") ||
           errorDescription.contains("insufficient") {
            return .quotaExceededError
        }

        // 无效响应
        if errorDescription.contains("invalid response") ||
           errorDescription.contains("parse") ||
           errorDescription.contains("decode") {
            return .invalidResponseError
        }

        return .unknownError
    }

    private func incrementErrorCount(for provider: APIProvider) {
        let currentCount = errorCounts[provider] ?? 0
        errorCounts[provider] = currentCount + 1
        lastErrorTime[provider] = Date()

        // 自动重置计数器（超过重置间隔）
        if let lastError = lastErrorTime[provider],
           Date().timeIntervalSince(lastError) > errorResetInterval {
            errorCounts[provider] = 1
        }
    }

    private func decideFallback(for provider: APIProvider, immediate: Bool) -> FallbackDecision {
        let errorCount = errorCounts[provider] ?? 0

        if immediate || errorCount >= maxErrorsBeforeFallback {
            // 降级到其他提供商
            let fallbackProvider = suggestFallbackProvider(for: provider)
            return .switchProvider(fallbackProvider)
        } else {
            // 继续使用当前提供商，但建议重试
            return .retry
        }
    }

    private func suggestFallbackProvider(for failedProvider: APIProvider) -> APIProvider {
        // 降级顺序：Claude → Gemini → OpenAI → Apple Intelligence
        switch failedProvider {
        case .claude:
            return .gemini  // Gemini 更便宜
        case .gemini:
            return .openai
        case .openai:
            return .appleIntelligence  // 本地免费
        case .appleIntelligence:
            return .claude  // 回到 Claude（可能网络已恢复）
        default:
            return .claude  // 其他情况默认 Claude
        }
    }
}

// MARK: - Error Types

enum ErrorType {
    case networkError           // 网络连接失败
    case authenticationError    // API Key 无效
    case rateLimitError         // 速率限制
    case invalidResponseError   // 响应格式错误
    case quotaExceededError     // 配额用尽
    case unknownError           // 未知错误
}

// MARK: - Fallback Decision

enum FallbackDecision {
    case retry                          // 重试当前提供商
    case switchProvider(APIProvider)    // 切换到指定提供商
    case abort(String)                  // 中止操作并显示错误消息

    var shouldSwitch: Bool {
        if case .switchProvider = self {
            return true
        }
        return false
    }

    var fallbackProvider: APIProvider? {
        if case .switchProvider(let provider) = self {
            return provider
        }
        return nil
    }
}
