//
//  AgentInsight.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData

/// 智能建议模型 - Agent 生成的个性化建议
@Model
final class AgentInsight {
    /// 唯一标识符
    var id: UUID

    /// 生成日期
    var date: Date

    /// 建议类型: nutrition, exercise, health, progress
    var type: String

    /// 优先级: 1-5，5 最高（红色告警）
    var priority: Int

    /// 触发器: mealRecorded, patternDetected, weeklyReview, goalAchieved, plateauDetected
    var trigger: String

    /// 建议标题（简短）
    var title: String

    /// 建议内容（详细描述）
    var content: String

    /// 是否有可操作项
    var actionable: Bool

    /// 操作按钮文本（如"查看详情"、"调整目标"）
    var actionText: String?

    /// 操作附加数据（JSON 编码）
    @Attribute(.externalStorage) var actionData: Data?

    /// 是否已读
    var read: Bool

    /// 是否已忽略
    var dismissed: Bool

    /// 创建时间
    var createdAt: Date

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        type: String,
        priority: Int,
        trigger: String,
        title: String,
        content: String,
        actionable: Bool = false,
        actionText: String? = nil,
        actionData: Data? = nil,
        read: Bool = false,
        dismissed: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.type = type
        self.priority = priority
        self.trigger = trigger
        self.title = title
        self.content = content
        self.actionable = actionable
        self.actionText = actionText
        self.actionData = actionData
        self.read = read
        self.dismissed = dismissed
        self.createdAt = createdAt
    }
}

// MARK: - 建议类型枚举

enum InsightType: String, Codable {
    case nutrition = "nutrition"   // 营养建议
    case exercise = "exercise"     // 运动建议
    case health = "health"         // 健康提醒
    case progress = "progress"     // 进度报告

    var displayName: String {
        switch self {
        case .nutrition: return "营养建议"
        case .exercise: return "运动建议"
        case .health: return "健康提醒"
        case .progress: return "进度报告"
        }
    }

    var iconName: String {
        switch self {
        case .nutrition: return "fork.knife"
        case .exercise: return "figure.run"
        case .health: return "heart.fill"
        case .progress: return "chart.line.uptrend.xyaxis"
        }
    }
}

// MARK: - 触发器类型枚举

enum InsightTrigger: String, Codable {
    case mealRecorded = "mealRecorded"           // 餐后分析
    case patternDetected = "patternDetected"     // 异常模式检测
    case weeklyReview = "weeklyReview"           // 周总结
    case goalAchieved = "goalAchieved"           // 目标达成
    case plateauDetected = "plateauDetected"     // 平台期检测

    var displayName: String {
        switch self {
        case .mealRecorded: return "餐后分析"
        case .patternDetected: return "异常检测"
        case .weeklyReview: return "周总结"
        case .goalAchieved: return "目标达成"
        case .plateauDetected: return "平台期"
        }
    }
}

// MARK: - 优先级辅助

extension AgentInsight {
    /// 优先级颜色
    var priorityColor: String {
        switch priority {
        case 5: return "red"        // 🔴 异常告警
        case 4: return "green"      // 🟢 目标达成
        case 3: return "orange"     // 🟠 重要提醒
        case 2: return "blue"       // 🔵 周总结
        default: return "gray"      // ⚪ 低优先级
        }
    }

    /// 优先级文本
    var priorityText: String {
        switch priority {
        case 5: return "紧急"
        case 4: return "重要"
        case 3: return "提醒"
        case 2: return "建议"
        default: return "一般"
        }
    }
}
