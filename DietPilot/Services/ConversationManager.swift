//
//  ConversationManager.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData

/// 对话管理器 - 管理与 AI 营养师的对话
actor ConversationManager {

    private let modelContext: ModelContext
    private let maxHistoryMessages = 20  // 保留最近 20 条消息作为上下文

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Public Methods

    /// 发送用户消息并获取 AI 回复
    func sendMessage(_ message: String) async throws -> String {
        // 1. 保存用户消息
        let userMessage = ConversationMessage(
            role: MessageRole.user.rawValue,
            content: message
        )
        modelContext.insert(userMessage)
        try modelContext.save()

        // 2. 获取对话历史
        let history = try await loadConversationHistory()

        // 3. 调用 LLM
        let response = try await callLLM(prompt: message, history: history)

        // 4. 保存 AI 回复
        let assistantMessage = ConversationMessage(
            role: MessageRole.assistant.rawValue,
            content: response
        )
        modelContext.insert(assistantMessage)
        try modelContext.save()

        return response
    }

    /// 清空对话历史
    func clearHistory() async throws {
        let descriptor = FetchDescriptor<ConversationMessage>()
        let messages = try modelContext.fetch(descriptor)
        for message in messages {
            modelContext.delete(message)
        }
        try modelContext.save()
    }

    // MARK: - Private Methods

    /// 加载对话历史（最近 N 条）
    private func loadConversationHistory() async throws -> [ConversationMessage] {
        let descriptor = FetchDescriptor<ConversationMessage>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )

        let allMessages = try modelContext.fetch(descriptor)
        return Array(allMessages.prefix(maxHistoryMessages).reversed())
    }

    /// 调用 LLM
    private func callLLM(prompt: String, history: [ConversationMessage]) async throws -> String {
        // 获取当前配置的 Agent 服务
        guard let config = await APIConfigurationManager.shared.currentConfiguration else {
            throw ConversationError.noAPIConfiguration
        }

        let service = await VisionServiceFactory.createService(for: config)

        // 检查是否支持 Agent 功能
        guard let agentService = service as? AgentServiceProtocol else {
            throw ConversationError.agentNotSupported
        }

        // 调用对话接口
        let response = try await agentService.chat(
            prompt: prompt,
            history: history
        )

        return response
    }
}

// MARK: - Errors

enum ConversationError: LocalizedError {
    case noAPIConfiguration
    case agentNotSupported
    case chatFailed(String)

    var errorDescription: String? {
        switch self {
        case .noAPIConfiguration:
            return "未配置 AI 服务，请前往设置配置 API"
        case .agentNotSupported:
            return "当前 AI 服务不支持对话功能"
        case .chatFailed(let message):
            return "对话失败：\(message)"
        }
    }
}
