//
//  InsightEngine.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData

/// 建议生成引擎 - 根据 Context 和触发器生成智能建议
actor InsightEngine {

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Public Methods

    /// 生成餐后建议
    func generateMealInsight(entry: FoodEntry, context: String) async throws -> AgentInsight {
        let prompt = buildMealAnalysisPrompt(entry: entry)

        // 调用 LLM
        let content = try await callLLM(prompt: prompt, context: context)

        // 创建建议对象
        let insight = AgentInsight(
            type: InsightType.nutrition.rawValue,
            priority: 3,  // 餐后建议优先级为 3（提醒级别）
            trigger: InsightTrigger.mealRecorded.rawValue,
            title: "餐后营养分析",
            content: content,
            actionable: false
        )

        return insight
    }

    /// 生成周总结
    func generateWeeklyReview() async throws -> AgentInsight {
        let contextBuilder = ContextBuilder(modelContext: modelContext)
        let context = await contextBuilder.buildWeeklyReviewContext()

        let prompt = """
        请基于用户本周的数据生成一份周总结报告（100-150 字），包括：

        1. 本周营养摄入情况（与目标对比）
        2. 本周体重变化
        3. 本周运动情况
        4. 与上周对比
        5. 下周改进建议

        请直接输出总结文本，语气鼓励、专业。
        """

        // 调用 LLM
        let content = try await callLLM(prompt: prompt, context: context)

        // 创建建议对象
        let insight = AgentInsight(
            type: InsightType.progress.rawValue,
            priority: 2,  // 周总结优先级为 2（蓝色）
            trigger: InsightTrigger.weeklyReview.rawValue,
            title: "本周总结",
            content: content,
            actionable: false
        )

        return insight
    }

    /// 生成异常模式告警
    func generatePatternAlert(patternType: PatternType) async throws -> AgentInsight {
        let contextBuilder = ContextBuilder(modelContext: modelContext)
        let context = await contextBuilder.buildPatternDetectionContext()

        let prompt = buildPatternAlertPrompt(patternType: patternType)

        // 调用 LLM
        let content = try await callLLM(prompt: prompt, context: context)

        // 创建建议对象（高优先级）
        let insight = AgentInsight(
            type: InsightType.health.rawValue,
            priority: 5,  // 异常告警优先级为 5（红色）
            trigger: InsightTrigger.patternDetected.rawValue,
            title: patternType.displayName,
            content: content,
            actionable: true,
            actionText: "查看详情"
        )

        return insight
    }

    // MARK: - Private Methods

    /// 构建餐后分析 Prompt
    private func buildMealAnalysisPrompt(entry: FoodEntry) -> String {
        return """
        用户刚记录了一餐：
        - 餐次：\(entry.mealTypeEnum.displayName)
        - 食物：\(entry.foodName)
        - 热量：\(Int(entry.calories)) kcal
        - 蛋白质：\(Int(entry.protein))g
        - 脂肪：\(Int(entry.fat))g
        - 碳水：\(Int(entry.carbohydrate))g

        基于以上信息和用户的完整数据，生成一条餐后建议（50-100 字），包括：
        1. 评估今日进度
        2. 给出后续餐次的建议（热量和营养素）
        3. 鼓励语

        请直接输出建议文本，不要有任何额外格式。
        """
    }

    /// 调用 LLM 生成建议
    private func callLLM(prompt: String, context: String) async throws -> String {
        // 获取当前配置的 Agent 服务
        guard let config = await APIConfigurationManager.shared.currentConfiguration else {
            throw InsightEngineError.noAPIConfiguration
        }

        let service = await VisionServiceFactory.createService(for: config)

        // 检查是否支持 Agent 功能
        guard let agentService = service as? AgentServiceProtocol else {
            throw InsightEngineError.agentNotSupported
        }

        // 调用 Agent 服务生成建议
        let response = try await agentService.generateInsight(
            prompt: prompt,
            context: context
        )

        return response
    }

    /// 计算优先级
    private func calculatePriority(trigger: InsightTrigger) -> Int {
        switch trigger {
        case .mealRecorded: return 3        // 🟡 提醒
        case .patternDetected: return 5     // 🔴 异常告警
        case .weeklyReview: return 2        // 🔵 周总结
        case .goalAchieved: return 4        // 🟢 目标达成
        case .plateauDetected: return 3     // 🟠 平台期
        }
    }

    /// 构建异常模式告警 Prompt
    private func buildPatternAlertPrompt(patternType: PatternType) -> String {
        switch patternType {
        case .calorieOverage:
            return """
            用户最近 3 天热量持续超标。

            基于用户数据，生成一条异常告警（50-100 字），包括：
            1. 说明超标情况（平均超标多少）
            2. 分析可能原因（哪餐、哪类食物）
            3. 给出具体建议
            4. 鼓励语

            请直接输出建议文本。
            """

        case .proteinDeficiency:
            return """
            用户最近 3 天蛋白质摄入不足。

            基于用户数据，生成一条建议（50-100 字），包括：
            1. 说明不足情况
            2. 给出具体补充建议（食物推荐）
            3. 鼓励语

            请直接输出建议文本。
            """

        case .irregularEating:
            return """
            用户最近饮食不规律（餐次不固定、时间不规律）。

            基于用户数据，生成一条建议（50-100 字），包括：
            1. 说明问题
            2. 给出改进建议
            3. 鼓励语

            请直接输出建议文本。
            """
        }
    }
}

// MARK: - Pattern Types

enum PatternType: String, Codable {
    case calorieOverage = "calorieOverage"           // 热量持续超标
    case proteinDeficiency = "proteinDeficiency"     // 蛋白质不足
    case irregularEating = "irregularEating"         // 饮食不规律

    var displayName: String {
        switch self {
        case .calorieOverage: return "⚠️ 热量持续超标"
        case .proteinDeficiency: return "⚠️ 蛋白质摄入不足"
        case .irregularEating: return "⚠️ 饮食不规律"
        }
    }
}

// MARK: - Errors

enum InsightEngineError: LocalizedError {
    case noAPIConfiguration
    case agentNotSupported
    case generationFailed(String)

    var errorDescription: String? {
        switch self {
        case .noAPIConfiguration:
            return "未配置 AI 服务，请前往设置配置 API"
        case .agentNotSupported:
            return "当前 AI 服务不支持智能建议功能"
        case .generationFailed(let message):
            return "建议生成失败：\(message)"
        }
    }
}
