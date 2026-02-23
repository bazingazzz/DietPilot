//
//  AgentCoordinator.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData
import Combine

/// Agent 系统总协调器 - 管理所有 Agent 逻辑和建议生成
@MainActor
class AgentCoordinator: ObservableObject {

    // MARK: - Published State

    /// 当前待查看的建议列表
    @Published var activeInsights: [AgentInsight] = []

    /// 是否正在分析中
    @Published var isAnalyzing: Bool = false

    // MARK: - Dependencies

    private let modelContext: ModelContext
    private let insightEngine: InsightEngine
    private let contextBuilder: ContextBuilder
    private let conversationManager: ConversationManager
    private let insightTracker: InsightTracker
    private let effectEvaluator: EffectEvaluator
    private let weeklyReportGenerator: WeeklyReportGenerator
    private let notificationManager = NotificationManager.shared

    // MARK: - Initialization

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.insightEngine = InsightEngine(modelContext: modelContext)
        self.contextBuilder = ContextBuilder(modelContext: modelContext)
        self.conversationManager = ConversationManager(modelContext: modelContext)
        self.insightTracker = InsightTracker(modelContext: modelContext)
        self.effectEvaluator = EffectEvaluator(modelContext: modelContext)
        self.weeklyReportGenerator = WeeklyReportGenerator(modelContext: modelContext)

        // 加载未读建议
        Task {
            await loadActiveInsights()
            // 检查过期建议
            await insightTracker.updateExpiredInsights()
            // 评估待评估的建议
            await effectEvaluator.evaluatePendingInsights()
            // 请求通知权限（如果未授权）
            if !notificationManager.notificationsEnabled {
                _ = await notificationManager.requestAuthorization()
                notificationManager.registerNotificationCategories()
            }
            // 设置周报定时提醒
            await notificationManager.scheduleWeeklyReportReminder()
        }
    }

    // MARK: - Public Methods

    /// 检查并生成智能建议（定时或事件触发）
    func checkAndGenerateInsights() async {
        guard !isAnalyzing else { return }

        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            // 1. 检查是否需要周总结（每周日晚 20:00）
            await checkAndGenerateWeeklyReview()

            // 2. 检查异常模式（连续超标、营养不足等）
            await checkAndGeneratePatternAlerts()

            print("✅ Agent: 检查建议生成条件完成")
        } catch {
            print("❌ Agent: 检查建议失败 - \(error.localizedDescription)")
        }
    }

    /// 处理餐后事件
    func onMealRecorded(_ entry: FoodEntry) async {
        guard !isAnalyzing else { return }

        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            print("🍽️ Agent: 处理餐后事件 - \(entry.foodName)")

            // 构建 Context
            let context = await contextBuilder.buildMealAnalysisContext(for: entry)

            // 生成建议
            let insight = try await insightEngine.generateMealInsight(
                entry: entry,
                context: context
            )

            // 保存并更新 UI
            modelContext.insert(insight)
            try modelContext.save()

            // 【新增】开始追踪建议
            await insightTracker.trackInsight(insight)

            await loadActiveInsights()

            // 【新增】推送高优先级通知（优先级 >= 4）
            if insight.priority >= 4 {
                await notificationManager.sendInsightNotification(
                    title: insight.title,
                    body: insight.content,
                    insightId: insight.id.uuidString,
                    priority: insight.priority
                )
            }

            print("✅ Agent: 餐后建议已生成 - \(insight.title)")
        } catch {
            print("❌ Agent: 餐后分析失败 - \(error.localizedDescription)")
        }
    }

    /// 处理体重记录事件
    func onWeightRecorded(_ record: WeightRecord) async {
        guard !isAnalyzing else { return }

        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            print("⚖️ Agent: 处理体重记录事件 - \(record.weightKg)kg")
            // TODO: Phase 3 实现体重变化分析
        } catch {
            print("❌ Agent: 体重分析失败 - \(error.localizedDescription)")
        }
    }

    /// 处理运动记录事件
    func onExerciseRecorded(_ exercise: ExerciseRecord) async {
        guard !isAnalyzing else { return }

        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            print("🏃 Agent: 处理运动记录事件 - \(exercise.displayName)")
            // TODO: Phase 3 实现运动分析
        } catch {
            print("❌ Agent: 运动分析失败 - \(error.localizedDescription)")
        }
    }

    /// 对话接口（辅助功能）
    func handleUserMessage(_ message: String) async throws -> String {
        guard !isAnalyzing else {
            throw AgentError.busyAnalyzing
        }

        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            let response = try await conversationManager.sendMessage(message)
            return response
        } catch {
            throw AgentError.conversationFailed(error.localizedDescription)
        }
    }

    // MARK: - Insight Management

    /// 标记建议为已读
    func markInsightAsRead(_ insight: AgentInsight) {
        insight.read = true
        try? modelContext.save()
    }

    /// 忽略建议
    func dismissInsight(_ insight: AgentInsight) {
        insight.dismissed = true
        try? modelContext.save()

        // 【新增】追踪忽略操作
        Task {
            await insightTracker.markAsIgnored(insightId: insight.id.uuidString)
            await loadActiveInsights()
        }
    }

    /// 用户反馈建议（有用/无用）
    func provideFeedback(for insight: AgentInsight, feedback: UserFeedback, note: String? = nil) {
        Task {
            await insightTracker.setUserFeedback(
                insightId: insight.id.uuidString,
                feedback: feedback,
                note: note
            )
        }
    }

    /// 生成周报
    func generateWeeklyReport(for date: Date = Date()) async throws -> WeeklyReport {
        return try await weeklyReportGenerator.generateWeeklyReport(for: date)
    }

    /// 获取建议统计信息
    func getInsightStatistics() async -> InsightStatistics {
        return await insightTracker.getStatistics()
    }

    // MARK: - Private Methods

    /// 加载未读且未忽略的建议
    private func loadActiveInsights() async {
        let descriptor = FetchDescriptor<AgentInsight>(
            predicate: #Predicate { insight in
                !insight.dismissed
            },
            sortBy: [
                SortDescriptor(\.priority, order: .reverse),  // 优先级从高到低
                SortDescriptor(\.createdAt, order: .reverse)  // 时间从新到旧
            ]
        )

        do {
            activeInsights = try modelContext.fetch(descriptor)
        } catch {
            print("❌ Agent: 加载建议失败 - \(error.localizedDescription)")
            activeInsights = []
        }
    }

    // MARK: - Advanced Checks (Phase 2)

    /// 检查并生成周总结
    private func checkAndGenerateWeeklyReview() async {
        let calendar = Calendar.current
        let now = Date()

        // 检查是否是周日
        guard calendar.component(.weekday, from: now) == 1 else {
            return
        }

        // 检查时间是否在 20:00-21:00 之间
        let hour = calendar.component(.hour, from: now)
        guard hour == 20 else {
            return
        }

        // 检查今天是否已经生成过周总结
        let today = calendar.startOfDay(for: now)
        let weeklyReviewTrigger = "weeklyReview"  // InsightTrigger.weeklyReview.rawValue
        let descriptor = FetchDescriptor<AgentInsight>(
            predicate: #Predicate { insight in
                insight.trigger == weeklyReviewTrigger &&
                insight.date >= today
            }
        )

        if (try? modelContext.fetch(descriptor).first) != nil {
            print("✅ Agent: 今日已生成周总结，跳过")
            return
        }

        // 生成周总结
        do {
            print("📊 Agent: 生成本周总结...")
            let insight = try await insightEngine.generateWeeklyReview()
            modelContext.insert(insight)
            try modelContext.save()

            // 【新增】追踪周总结
            await insightTracker.trackInsight(insight)

            await loadActiveInsights()

            // 【新增】推送周报通知
            await notificationManager.sendWeeklyReportNotification()

            print("✅ Agent: 周总结已生成")
        } catch {
            print("❌ Agent: 周总结生成失败 - \(error.localizedDescription)")
        }
    }

    /// 检查并生成异常模式告警
    private func checkAndGeneratePatternAlerts() async {
        // 1. 检查热量持续超标（最近 3 天）
        await checkCalorieOverage()

        // 2. 检查蛋白质不足（最近 3 天）
        await checkProteinDeficiency()

        // 3. 检查饮食不规律（最近 7 天）
        await checkIrregularEating()
    }

    /// 检查热量持续超标
    private func checkCalorieOverage() async {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let threeDaysAgo = calendar.date(byAdding: .day, value: -3, to: today)!

        // 获取最近 3 天的食物记录
        let foodDescriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate { entry in
                entry.date >= threeDaysAgo
            }
        )

        guard let entries = try? modelContext.fetch(foodDescriptor),
              let goal = try? modelContext.fetch(FetchDescriptor<DailyGoal>()).first else {
            return
        }

        // 按日期分组
        let groupedByDate = Dictionary(grouping: entries) { entry in
            calendar.startOfDay(for: entry.date)
        }

        // 检查是否连续 3 天超标
        var overageDays = 0
        for day in 0..<3 {
            guard let date = calendar.date(byAdding: .day, value: -day, to: today),
                  let dayEntries = groupedByDate[date] else {
                continue
            }

            let totalCalories = dayEntries.reduce(0.0) { $0 + $1.calories }
            if totalCalories > goal.calorieTarget * 1.15 {  // 超标 15%+
                overageDays += 1
            }
        }

        if overageDays >= 3 {
            // 检查今天是否已经生成过此类告警
            let patternDetectedTrigger = "patternDetected"  // InsightTrigger.patternDetected.rawValue
            let alertDescriptor = FetchDescriptor<AgentInsight>(
                predicate: #Predicate { insight in
                    insight.trigger == patternDetectedTrigger &&
                    insight.date >= today &&
                    insight.title.contains("热量")
                }
            )

            if (try? modelContext.fetch(alertDescriptor).first) != nil {
                return  // 今天已生成，跳过
            }

            // 生成告警
            do {
                print("⚠️ Agent: 检测到热量持续超标，生成告警...")
                let insight = try await insightEngine.generatePatternAlert(patternType: .calorieOverage)
                modelContext.insert(insight)
                try modelContext.save()

                // 【新增】追踪告警
                await insightTracker.trackInsight(insight)

                await loadActiveInsights()

                // 【新增】推送高优先级告警通知
                await notificationManager.sendInsightNotification(
                    title: insight.title,
                    body: insight.content,
                    insightId: insight.id.uuidString,
                    priority: insight.priority
                )

                print("✅ Agent: 热量超标告警已生成")
            } catch {
                print("❌ Agent: 告警生成失败 - \(error.localizedDescription)")
            }
        }
    }

    /// 检查蛋白质不足
    private func checkProteinDeficiency() async {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let threeDaysAgo = calendar.date(byAdding: .day, value: -3, to: today)!

        // 获取最近 3 天的食物记录
        let foodDescriptor = FetchDescriptor<FoodEntry>(
            predicate: #Predicate { entry in
                entry.date >= threeDaysAgo
            }
        )

        guard let entries = try? modelContext.fetch(foodDescriptor),
              let goal = try? modelContext.fetch(FetchDescriptor<DailyGoal>()).first else {
            return
        }

        // 按日期分组
        let groupedByDate = Dictionary(grouping: entries) { entry in
            calendar.startOfDay(for: entry.date)
        }

        // 检查是否连续 3 天蛋白质不足
        var deficientDays = 0
        for day in 0..<3 {
            guard let date = calendar.date(byAdding: .day, value: -day, to: today),
                  let dayEntries = groupedByDate[date] else {
                continue
            }

            let totalProtein = dayEntries.reduce(0.0) { $0 + $1.protein }
            if totalProtein < goal.proteinTarget * 0.8 {  // 不足 20%+
                deficientDays += 1
            }
        }

        if deficientDays >= 3 {
            // 检查今天是否已经生成过此类告警
            let patternDetectedTrigger = "patternDetected"  // InsightTrigger.patternDetected.rawValue
            let alertDescriptor = FetchDescriptor<AgentInsight>(
                predicate: #Predicate { insight in
                    insight.trigger == patternDetectedTrigger &&
                    insight.date >= today &&
                    insight.title.contains("蛋白质")
                }
            )

            if (try? modelContext.fetch(alertDescriptor).first) != nil {
                return  // 今天已生成，跳过
            }

            // 生成告警
            do {
                print("⚠️ Agent: 检测到蛋白质持续不足，生成告警...")
                let insight = try await insightEngine.generatePatternAlert(patternType: .proteinDeficiency)
                modelContext.insert(insight)
                try modelContext.save()

                // 【新增】追踪告警
                await insightTracker.trackInsight(insight)

                await loadActiveInsights()

                // 【新增】推送高优先级告警通知
                await notificationManager.sendInsightNotification(
                    title: insight.title,
                    body: insight.content,
                    insightId: insight.id.uuidString,
                    priority: insight.priority
                )

                print("✅ Agent: 蛋白质不足告警已生成")
            } catch {
                print("❌ Agent: 告警生成失败 - \(error.localizedDescription)")
            }
        }
    }

    /// 检查饮食不规律（TODO: Phase 3 优化）
    private func checkIrregularEating() async {
        // TODO: 实现饮食规律性检查
        // 例如：餐次不固定、时间不规律等
    }
}

// MARK: - Agent Errors

enum AgentError: LocalizedError {
    case busyAnalyzing
    case conversationFailed(String)
    case insightGenerationFailed(String)

    var errorDescription: String? {
        switch self {
        case .busyAnalyzing:
            return "系统正在分析中，请稍候..."
        case .conversationFailed(let message):
            return "对话失败：\(message)"
        case .insightGenerationFailed(let message):
            return "建议生成失败：\(message)"
        }
    }
}
