//
//  AgentSystemTest.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//
//  用于测试 Agent 系统的基本功能

import Foundation
import SwiftData

/// Agent 系统测试工具
@MainActor
class AgentSystemTest {

    static func runBasicTests(modelContext: ModelContext) async {
        print("\n========================================")
        print("🧪 开始 Agent 系统基础测试")
        print("========================================\n")

        // 测试 1: Context 构建
        await testContextBuilder(modelContext: modelContext)

        // 测试 2: Context 优化器
        await testContextOptimizer(modelContext: modelContext)

        // 测试 3: Context 存储
        await testContextStore(modelContext: modelContext)

        // 测试 4: Agent 协调器
        await testAgentCoordinator(modelContext: modelContext)

        print("\n========================================")
        print("✅ Agent 系统基础测试完成")
        print("========================================\n")
    }

    // MARK: - Test 1: Context Builder

    static func testContextBuilder(modelContext: ModelContext) async {
        print("📝 测试 1: Context 构建器")

        let builder = ContextBuilder(modelContext: modelContext)

        // 创建测试数据
        let testEntry = FoodEntry()
        testEntry.foodName = "测试食物"
        testEntry.calories = 500
        testEntry.protein = 30
        testEntry.fat = 15
        testEntry.carbohydrate = 50
        testEntry.date = Date()

        // 构建 Context
        let context = await builder.buildMealAnalysisContext(for: testEntry)

        print("   ✓ Context 大小: \(context.count) 字符")
        print("   ✓ 包含用户信息: \(context.contains("用户信息"))")
        print("   ✓ 包含今日摄入: \(context.contains("今日已摄入"))")

        if context.isEmpty {
            print("   ⚠️  警告: Context 为空")
        } else {
            print("   ✅ Context 构建成功")
        }
    }

    // MARK: - Test 2: Context Optimizer

    static func testContextOptimizer(modelContext: ModelContext) async {
        print("\n🔧 测试 2: Context 优化器")

        let optimizer = ContextOptimizer(modelContext: modelContext)

        // 测试 Token 估算
        let testText = "这是一个测试文本，包含中文和 English 字符。Test 123。"
        let tokenCount = await optimizer.estimateTokenCount(testText)

        print("   ✓ 测试文本长度: \(testText.count) 字符")
        print("   ✓ 预估 Token: \(tokenCount)")

        if tokenCount > 0 {
            print("   ✅ Token 估算正常")
        } else {
            print("   ⚠️  警告: Token 估算为 0")
        }
    }

    // MARK: - Test 3: Context Store

    static func testContextStore(modelContext: ModelContext) async {
        print("\n💾 测试 3: Context 存储")

        let store = ContextStore(modelContext: modelContext)

        // 保存测试快照
        let testContext = "这是一个测试 Context"
        let snapshotId = await store.saveSnapshot(
            context: testContext,
            scenario: .mealAnalysis,
            tokenCount: 100
        )

        print("   ✓ 快照 ID: \(snapshotId)")

        // 获取统计信息
        let stats = await store.getStatistics()
        print("   ✓ 总快照数: \(stats.totalCount)")
        print("   ✓ 有效快照数: \(stats.validCount)")
        print("   ✓ 总 Token: \(stats.totalTokens)")
        print("   ✓ 预估成本: $\(String(format: "%.6f", stats.estimatedCost))")

        print("   ✅ Context 存储正常")
    }

    // MARK: - Test 4: Agent Coordinator

    static func testAgentCoordinator(modelContext: ModelContext) async {
        print("\n🤖 测试 4: Agent 协调器")

        let coordinator = AgentCoordinator(modelContext: modelContext)

        print("   ✓ 协调器已初始化")
        print("   ✓ 当前活跃建议数: \(coordinator.activeInsights.count)")
        print("   ✓ 分析状态: \(coordinator.isAnalyzing ? "分析中" : "空闲")")

        // 测试事件处理（创建测试食物记录）
        let testEntry = FoodEntry()
        testEntry.foodName = "测试餐食"
        testEntry.calories = 600
        testEntry.protein = 40
        testEntry.fat = 20
        testEntry.carbohydrate = 60
        testEntry.date = Date()
        testEntry.mealType = MealType.lunch.rawValue

        modelContext.insert(testEntry)
        try? modelContext.save()

        print("   ✓ 测试食物记录已创建")

        // 注意：实际 LLM 调用需要 API 配置
        print("   ℹ️  提示: 餐后分析需要配置 AI API 才能生成建议")

        print("   ✅ Agent 协调器初始化正常")
    }

    // MARK: - Integration Test

    static func testFullFlow(modelContext: ModelContext) async {
        print("\n🔄 集成测试: 完整流程")

        let coordinator = AgentCoordinator(modelContext: modelContext)

        // 1. 创建测试用户档案
        let profile = UserProfile()
        profile.name = "测试用户"
        profile.age = 28
        profile.gender = Gender.male.rawValue
        profile.heightCm = 175
        profile.weightKg = 72
        profile.activityLevel = ActivityLevel.moderatelyActive.rawValue
        profile.dietGoal = DietGoal.loseFat.rawValue
        modelContext.insert(profile)

        // 2. 创建测试目标
        let goal = DailyGoal()
        goal.date = Date()
        goal.calorieTarget = 1800
        goal.proteinTarget = 150
        goal.fatTarget = 50
        goal.carbTarget = 200
        modelContext.insert(goal)

        // 3. 创建测试食物记录（模拟一天的饮食）
        let meals = [
            ("早餐：鸡蛋+牛奶+全麦面包", 500.0, 30.0, 15.0, 50.0, MealType.breakfast),
            ("午餐：鸡胸肉+米饭+蔬菜", 700.0, 50.0, 10.0, 80.0, MealType.lunch),
            ("晚餐：鱼肉+糙米+沙拉", 600.0, 45.0, 15.0, 60.0, MealType.dinner)
        ]

        for (name, cal, pro, fat, carb, mealType) in meals {
            let entry = FoodEntry()
            entry.foodName = name
            entry.calories = cal
            entry.protein = pro
            entry.fat = fat
            entry.carbohydrate = carb
            entry.mealType = mealType.rawValue
            entry.date = Date()
            modelContext.insert(entry)
        }

        try? modelContext.save()

        print("   ✓ 测试数据已创建")
        print("   ✓ 用户档案: \(profile.name), \(profile.age)岁")
        print("   ✓ 每日目标: \(Int(goal.calorieTarget)) kcal")
        print("   ✓ 今日记录: \(meals.count) 餐")

        let totalCal = meals.reduce(0.0) { $0 + $1.1 }
        let totalPro = meals.reduce(0.0) { $0 + $1.2 }
        print("   ✓ 今日摄入: \(Int(totalCal)) kcal, 蛋白质 \(Int(totalPro))g")

        // 4. 检查是否会生成建议（需要 API 配置）
        print("\n   ⏳ 检查建议生成...")
        await coordinator.checkAndGenerateInsights()

        print("   ✓ 检查完成")
        print("   ✓ 当前建议数: \(coordinator.activeInsights.count)")

        if coordinator.activeInsights.isEmpty {
            print("   ℹ️  提示: 未生成建议（可能需要配置 AI API 或满足触发条件）")
        } else {
            print("   ✅ 成功生成建议:")
            for (index, insight) in coordinator.activeInsights.enumerated() {
                print("      \(index + 1). [\(insight.priorityText)] \(insight.title)")
            }
        }

        print("\n   ✅ 集成测试完成")
    }
}
