//
//  InsightExecution.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData

/// 建议执行记录模型 - 追踪建议的效果
@Model
final class InsightExecution {
    /// 唯一标识符
    var id: UUID

    /// 关联的建议 ID
    var insightId: String

    /// 建议类型
    var insightType: String

    /// 建议内容摘要
    var insightSummary: String

    /// 执行状态: pending, executed, ignored, expired
    var status: String

    /// 创建时间（建议生成时间）
    var createdAt: Date

    /// 执行时间（用户采纳建议的时间）
    var executedAt: Date?

    /// 评估时间（7 天后自动评估）
    var evaluatedAt: Date?

    /// 效果评分: improved, no_change, worsened, unknown
    var effectRating: String?

    /// 效果详情（数据对比）
    @Attribute(.externalStorage) var effectDetails: String?

    /// 用户反馈: helpful, not_helpful, null
    var userFeedback: String?

    /// 用户反馈备注
    var userFeedbackNote: String?

    init(
        id: UUID = UUID(),
        insightId: String,
        insightType: String,
        insightSummary: String,
        status: String = ExecutionStatus.pending.rawValue,
        createdAt: Date = Date(),
        executedAt: Date? = nil,
        evaluatedAt: Date? = nil,
        effectRating: String? = nil,
        effectDetails: String? = nil,
        userFeedback: String? = nil,
        userFeedbackNote: String? = nil
    ) {
        self.id = id
        self.insightId = insightId
        self.insightType = insightType
        self.insightSummary = insightSummary
        self.status = status
        self.createdAt = createdAt
        self.executedAt = executedAt
        self.evaluatedAt = evaluatedAt
        self.effectRating = effectRating
        self.effectDetails = effectDetails
        self.userFeedback = userFeedback
        self.userFeedbackNote = userFeedbackNote
    }
}

// MARK: - Execution Status

enum ExecutionStatus: String, Codable {
    case pending = "pending"       // 待执行
    case executed = "executed"     // 已执行
    case ignored = "ignored"       // 已忽略
    case expired = "expired"       // 已过期

    var displayName: String {
        switch self {
        case .pending: return "待执行"
        case .executed: return "已执行"
        case .ignored: return "已忽略"
        case .expired: return "已过期"
        }
    }
}

// MARK: - Effect Rating

enum EffectRating: String, Codable {
    case improved = "improved"         // 有改善
    case noChange = "no_change"        // 无变化
    case worsened = "worsened"         // 恶化
    case unknown = "unknown"           // 未知（数据不足）

    var displayName: String {
        switch self {
        case .improved: return "有效果"
        case .noChange: return "无变化"
        case .worsened: return "效果不佳"
        case .unknown: return "数据不足"
        }
    }

    var iconName: String {
        switch self {
        case .improved: return "arrow.up.circle.fill"
        case .noChange: return "minus.circle.fill"
        case .worsened: return "arrow.down.circle.fill"
        case .unknown: return "questionmark.circle.fill"
        }
    }

    var color: String {
        switch self {
        case .improved: return "green"
        case .noChange: return "gray"
        case .worsened: return "red"
        case .unknown: return "orange"
        }
    }
}

// MARK: - User Feedback

enum UserFeedback: String, Codable {
    case helpful = "helpful"           // 有用
    case notHelpful = "not_helpful"    // 无用

    var displayName: String {
        switch self {
        case .helpful: return "有用"
        case .notHelpful: return "无用"
        }
    }
}

// MARK: - Extensions

extension InsightExecution {
    /// 是否应该评估（7 天后）
    var shouldEvaluate: Bool {
        guard evaluatedAt == nil,
              status == ExecutionStatus.executed.rawValue else {
            return false
        }

        let daysSinceExecution = Calendar.current.dateComponents(
            [.day],
            from: executedAt ?? createdAt,
            to: Date()
        ).day ?? 0

        return daysSinceExecution >= 7
    }

    /// 是否已过期（14 天未执行）
    var isExpired: Bool {
        guard status == ExecutionStatus.pending.rawValue else {
            return false
        }

        let daysSinceCreation = Calendar.current.dateComponents(
            [.day],
            from: createdAt,
            to: Date()
        ).day ?? 0

        return daysSinceCreation >= 14
    }

    /// 标记为已执行
    func markAsExecuted() {
        status = ExecutionStatus.executed.rawValue
        executedAt = Date()
    }

    /// 标记为已忽略
    func markAsIgnored() {
        status = ExecutionStatus.ignored.rawValue
    }

    /// 标记为已过期
    func markAsExpired() {
        status = ExecutionStatus.expired.rawValue
    }

    /// 设置效果评分
    func setEffectRating(_ rating: EffectRating, details: String? = nil) {
        effectRating = rating.rawValue
        effectDetails = details
        evaluatedAt = Date()
    }

    /// 设置用户反馈
    func setUserFeedback(_ feedback: UserFeedback, note: String? = nil) {
        userFeedback = feedback.rawValue
        userFeedbackNote = note
    }
}
