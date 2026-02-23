//
//  ContextOptimizer.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData

/// Context 压缩与优化器 - 减少 Token 使用量
actor ContextOptimizer {

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Public Methods

    /// 压缩食物记录历史（时间窗口策略）
    /// - Parameters:
    ///   - entries: 所有食物记录
    ///   - currentDate: 当前日期
    /// - Returns: 压缩后的文本
    func compressFoodHistory(entries: [FoodEntry], currentDate: Date) -> String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: currentDate)

        // 按日期分组
        let groupedByDate = Dictionary(grouping: entries) { entry in
            calendar.startOfDay(for: entry.date)
        }

        var result = ""

        // 1. 最近 3 天：完整记录
        let recent3Days = (0..<3).compactMap { dayOffset -> Date? in
            calendar.date(byAdding: .day, value: -dayOffset, to: today)
        }

        if !recent3Days.isEmpty {
            result += "## 最近 3 天详细记录\n"
            for date in recent3Days.reversed() {
                if let dayEntries = groupedByDate[date], !dayEntries.isEmpty {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "M月d日"
                    let dateString = formatter.string(from: date)

                    result += "\n**\(dateString)**\n"
                    for entry in dayEntries.sorted(by: { $0.date < $1.date }) {
                        result += "- \(entry.toContextSummary())\n"
                    }

                    let summary = dayEntries.dailySummary()
                    result += "  📊 \(summary.toContextString())\n"
                }
            }
            result += "\n"
        }

        // 2. 4-7 天：每日汇总
        let days4to7 = (3..<7).compactMap { dayOffset -> Date? in
            calendar.date(byAdding: .day, value: -dayOffset, to: today)
        }

        if !days4to7.isEmpty {
            result += "## 4-7 天前汇总\n"
            for date in days4to7.reversed() {
                if let dayEntries = groupedByDate[date], !dayEntries.isEmpty {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "M月d日"
                    let dateString = formatter.string(from: date)

                    let summary = dayEntries.dailySummary()
                    result += "- \(dateString): \(summary.toContextString())\n"
                }
            }
            result += "\n"
        }

        // 3. 8-30 天：每周趋势
        let days8to30 = (7..<30).compactMap { dayOffset -> Date? in
            calendar.date(byAdding: .day, value: -dayOffset, to: today)
        }

        if !days8to30.isEmpty {
            result += "## 8-30 天前周趋势\n"

            // 按周分组
            let weekGrouped = Dictionary(grouping: days8to30.compactMap { date in
                groupedByDate[date]
            }.flatMap { $0 }) { entry in
                calendar.component(.weekOfYear, from: entry.date)
            }

            for (week, weekEntries) in weekGrouped.sorted(by: { $0.key > $1.key }) {
                let avgCalories = weekEntries.map { $0.calories }.reduce(0, +) / Double(weekEntries.count)
                let avgProtein = weekEntries.map { $0.protein }.reduce(0, +) / Double(weekEntries.count)

                result += "- 第\(week)周平均: \(Int(avgCalories)) kcal/天, 蛋白质 \(Int(avgProtein))g/天\n"
            }
            result += "\n"
        }

        return result
    }

    /// 使用 LLM 生成历史摘要（预计算）
    /// - Parameter prompt: 原始数据
    /// - Returns: 压缩后的摘要
    func generateSummaryWithLLM(prompt: String) async throws -> String {
        // 获取当前配置的 Agent 服务
        guard let config = await APIConfigurationManager.shared.currentConfiguration else {
            throw ContextOptimizerError.noAPIConfiguration
        }

        let service = await VisionServiceFactory.createService(for: config)

        // 检查是否支持 Agent 功能
        guard let agentService = service as? AgentServiceProtocol else {
            throw ContextOptimizerError.agentNotSupported
        }

        // 调用 summarize 方法
        let summary = try await agentService.summarize(prompt: prompt)
        return summary
    }

    /// 估算 Token 数量（简单估算：英文约 4 字符/token，中文约 2 字符/token）
    func estimateTokenCount(_ text: String) -> Int {
        // 简化版：统计中文字符
        var chineseCount = 0
        for scalar in text.unicodeScalars {
            if (0x4E00...0x9FFF).contains(scalar.value) {
                chineseCount += 1
            }
        }

        let totalChars = text.count
        let englishChars = totalChars - chineseCount

        // 中文约 2 字符/token，英文约 4 字符/token
        return (chineseCount / 2) + (englishChars / 4)
    }

    /// 控制 Context 大小（如超出限制，使用 LLM 进一步压缩）
    /// - Parameters:
    ///   - context: 原始 Context
    ///   - maxTokens: 最大 Token 限制
    /// - Returns: 压缩后的 Context
    func ensureTokenLimit(context: String, maxTokens: Int) async throws -> String {
        let currentTokens = estimateTokenCount(context)

        if currentTokens <= maxTokens {
            return context
        }

        // 超出限制，使用 LLM 压缩
        print("⚠️ Context 超出限制（\(currentTokens)/\(maxTokens) tokens），使用 LLM 压缩...")

        let compressPrompt = """
        请将以下用户健康数据压缩为简洁的摘要（控制在 \(maxTokens * 2) 字符内）：

        \(context)

        要求：
        1. 保留关键数值和趋势
        2. 删除冗余描述
        3. 使用简洁的语言
        """

        return try await generateSummaryWithLLM(prompt: compressPrompt)
    }
}

// MARK: - Errors

enum ContextOptimizerError: LocalizedError {
    case noAPIConfiguration
    case agentNotSupported
    case compressionFailed(String)

    var errorDescription: String? {
        switch self {
        case .noAPIConfiguration:
            return "未配置 AI 服务"
        case .agentNotSupported:
            return "当前 AI 服务不支持摘要功能"
        case .compressionFailed(let message):
            return "压缩失败：\(message)"
        }
    }
}

