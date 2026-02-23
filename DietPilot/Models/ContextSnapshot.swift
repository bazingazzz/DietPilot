//
//  ContextSnapshot.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData

/// Context 快照模型 - 用于缓存和优化 LLM 调用
@Model
final class ContextSnapshot {
    /// 唯一标识符
    var id: UUID

    /// 快照日期
    var date: Date

    /// 场景类型: mealAnalysis, weeklyReview, patternDetection, conversation
    var scenarioType: String

    /// 压缩后的 Context 内容（JSON 或摘要文本）
    @Attribute(.externalStorage) var compressedContext: String

    /// Token 数量（预估）
    var tokenCount: Int

    /// 有效期（过期后需要重新生成）
    var validUntil: Date

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        scenarioType: String,
        compressedContext: String,
        tokenCount: Int,
        validUntil: Date
    ) {
        self.id = id
        self.date = date
        self.scenarioType = scenarioType
        self.compressedContext = compressedContext
        self.tokenCount = tokenCount
        self.validUntil = validUntil
    }
}

// MARK: - 场景类型枚举

enum ContextScenario: String, Codable {
    case mealAnalysis = "mealAnalysis"           // 餐后分析
    case weeklyReview = "weeklyReview"           // 周总结
    case patternDetection = "patternDetection"   // 异常模式检测
    case conversation = "conversation"           // 对话场景

    var displayName: String {
        switch self {
        case .mealAnalysis: return "餐后分析"
        case .weeklyReview: return "周总结"
        case .patternDetection: return "异常检测"
        case .conversation: return "对话"
        }
    }

    /// 默认有效期（小时）
    var defaultValidityHours: Int {
        switch self {
        case .mealAnalysis: return 1      // 1 小时后过期
        case .weeklyReview: return 24     // 24 小时后过期
        case .patternDetection: return 12 // 12 小时后过期
        case .conversation: return 2      // 2 小时后过期
        }
    }
}

// MARK: - 辅助扩展

extension ContextSnapshot {
    /// 检查快照是否仍然有效
    var isValid: Bool {
        return Date() < validUntil
    }

    /// 检查快照是否已过期
    var isExpired: Bool {
        return !isValid
    }

    /// 剩余有效时间（秒）
    var remainingValidity: TimeInterval {
        return validUntil.timeIntervalSince(Date())
    }

    /// 预估成本（基于 token 数量，Claude Sonnet 定价）
    var estimatedCost: Double {
        let inputCostPer1M = 3.0  // $3 / 1M tokens
        return Double(tokenCount) / 1_000_000.0 * inputCostPer1M
    }
}
