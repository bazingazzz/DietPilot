//
//  ConversationMessage.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData

/// 对话消息模型 - 用于 AI 营养师对话功能
@Model
final class ConversationMessage {
    /// 唯一标识符
    var id: UUID

    /// 角色: "user" 或 "assistant"
    var role: String

    /// 消息内容
    var content: String

    /// 时间戳
    var timestamp: Date

    /// 关联的 Context 快照 ID（可选，用于追溯）
    var contextSnapshotId: String?

    init(
        id: UUID = UUID(),
        role: String,
        content: String,
        timestamp: Date = Date(),
        contextSnapshotId: String? = nil
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
        self.contextSnapshotId = contextSnapshotId
    }
}

// MARK: - 消息角色枚举

enum MessageRole: String, Codable {
    case user = "user"
    case assistant = "assistant"

    var displayName: String {
        switch self {
        case .user: return "我"
        case .assistant: return "AI 营养师"
        }
    }
}

// MARK: - 辅助扩展

extension ConversationMessage {
    /// 是否是用户消息
    var isUser: Bool {
        return role == MessageRole.user.rawValue
    }

    /// 是否是助手消息
    var isAssistant: Bool {
        return role == MessageRole.assistant.rawValue
    }

    /// 格式化的时间
    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: timestamp)
    }
}
