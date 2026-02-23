//
//  InsightTracker.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData

/// 建议追踪服务 - 追踪建议的执行和效果
actor InsightTracker {

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Public Methods

    /// 创建执行记录（建议生成时调用）
    func trackInsight(_ insight: AgentInsight) {
        let execution = InsightExecution(
            insightId: insight.id.uuidString,
            insightType: insight.type,
            insightSummary: insight.title,
            status: ExecutionStatus.pending.rawValue,
            createdAt: insight.createdAt
        )

        modelContext.insert(execution)
        try? modelContext.save()

        print("📊 开始追踪建议: \(insight.title)")
    }

    /// 标记建议为已执行（用户采纳建议时调用）
    func markAsExecuted(insightId: String) {
        let descriptor = FetchDescriptor<InsightExecution>(
            predicate: #Predicate { execution in
                execution.insightId == insightId
            }
        )

        guard let execution = try? modelContext.fetch(descriptor).first else {
            return
        }

        execution.markAsExecuted()
        try? modelContext.save()

        print("✅ 建议已执行: \(execution.insightSummary)")
    }

    /// 标记建议为已忽略（用户忽略建议时调用）
    func markAsIgnored(insightId: String) {
        let descriptor = FetchDescriptor<InsightExecution>(
            predicate: #Predicate { execution in
                execution.insightId == insightId
            }
        )

        guard let execution = try? modelContext.fetch(descriptor).first else {
            return
        }

        execution.markAsIgnored()
        try? modelContext.save()

        print("🚫 建议已忽略: \(execution.insightSummary)")
    }

    /// 检查并更新过期的建议
    func updateExpiredInsights() {
        let descriptor = FetchDescriptor<InsightExecution>(
            predicate: #Predicate { execution in
                execution.status == "pending"
            }
        )

        guard let executions = try? modelContext.fetch(descriptor) else {
            return
        }

        var expiredCount = 0
        for execution in executions {
            if execution.isExpired {
                execution.markAsExpired()
                expiredCount += 1
            }
        }

        if expiredCount > 0 {
            try? modelContext.save()
            print("⏰ 已标记 \(expiredCount) 个过期建议")
        }
    }

    /// 获取待评估的建议
    func getPendingEvaluations() -> [InsightExecution] {
        let descriptor = FetchDescriptor<InsightExecution>(
            predicate: #Predicate { execution in
                execution.status == "executed" &&
                execution.evaluatedAt == nil
            },
            sortBy: [SortDescriptor(\.executedAt)]
        )

        guard let executions = try? modelContext.fetch(descriptor) else {
            return []
        }

        return executions.filter { $0.shouldEvaluate }
    }

    /// 设置用户反馈
    func setUserFeedback(
        insightId: String,
        feedback: UserFeedback,
        note: String? = nil
    ) {
        let descriptor = FetchDescriptor<InsightExecution>(
            predicate: #Predicate { execution in
                execution.insightId == insightId
            }
        )

        guard let execution = try? modelContext.fetch(descriptor).first else {
            return
        }

        execution.setUserFeedback(feedback, note: note)
        try? modelContext.save()

        print("💬 用户反馈已记录: \(feedback.displayName)")
    }

    // MARK: - Statistics

    /// 获取建议统计信息
    func getStatistics() -> InsightStatistics {
        let descriptor = FetchDescriptor<InsightExecution>()

        guard let executions = try? modelContext.fetch(descriptor) else {
            return InsightStatistics(
                totalCount: 0,
                executedCount: 0,
                ignoredCount: 0,
                expiredCount: 0,
                pendingCount: 0,
                improvedCount: 0,
                helpfulCount: 0,
                executionRate: 0,
                improvementRate: 0,
                helpfulRate: 0
            )
        }

        let totalCount = executions.count
        let executedCount = executions.filter { $0.status == ExecutionStatus.executed.rawValue }.count
        let ignoredCount = executions.filter { $0.status == ExecutionStatus.ignored.rawValue }.count
        let expiredCount = executions.filter { $0.status == ExecutionStatus.expired.rawValue }.count
        let pendingCount = executions.filter { $0.status == ExecutionStatus.pending.rawValue }.count

        let evaluatedExecutions = executions.filter { $0.evaluatedAt != nil }
        let improvedCount = evaluatedExecutions.filter { $0.effectRating == EffectRating.improved.rawValue }.count

        let feedbackExecutions = executions.filter { $0.userFeedback != nil }
        let helpfulCount = feedbackExecutions.filter { $0.userFeedback == UserFeedback.helpful.rawValue }.count

        let executionRate = totalCount > 0 ? Double(executedCount) / Double(totalCount) : 0
        let improvementRate = evaluatedExecutions.count > 0
            ? Double(improvedCount) / Double(evaluatedExecutions.count)
            : 0
        let helpfulRate = feedbackExecutions.count > 0
            ? Double(helpfulCount) / Double(feedbackExecutions.count)
            : 0

        return InsightStatistics(
            totalCount: totalCount,
            executedCount: executedCount,
            ignoredCount: ignoredCount,
            expiredCount: expiredCount,
            pendingCount: pendingCount,
            improvedCount: improvedCount,
            helpfulCount: helpfulCount,
            executionRate: executionRate,
            improvementRate: improvementRate,
            helpfulRate: helpfulRate
        )
    }
}

// MARK: - Statistics Model

struct InsightStatistics {
    let totalCount: Int
    let executedCount: Int
    let ignoredCount: Int
    let expiredCount: Int
    let pendingCount: Int
    let improvedCount: Int
    let helpfulCount: Int

    let executionRate: Double       // 执行率
    let improvementRate: Double     // 改善率
    let helpfulRate: Double         // 有用率

    var description: String {
        return """
        建议统计：
        - 总数：\(totalCount) 条
        - 已执行：\(executedCount) 条
        - 已忽略：\(ignoredCount) 条
        - 已过期：\(expiredCount) 条
        - 待处理：\(pendingCount) 条
        - 效果改善：\(improvedCount) 条
        - 用户认为有用：\(helpfulCount) 条
        - 执行率：\(String(format: "%.1f", executionRate * 100))%
        - 改善率：\(String(format: "%.1f", improvementRate * 100))%
        - 有用率：\(String(format: "%.1f", helpfulRate * 100))%
        """
    }
}
