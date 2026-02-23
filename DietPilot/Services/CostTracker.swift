//
//  CostTracker.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation

/// API 成本追踪器 - 追踪 LLM 调用的 token 使用量和成本
actor CostTracker {

    static let shared = CostTracker()

    private var usageRecords: [UsageRecord] = []

    // MARK: - Pricing (Claude Sonnet 4.6)

    private let pricing: [APIProvider: Pricing] = [
        .claude: Pricing(
            inputPricePerMillion: 3.0,   // $3 / 1M tokens
            outputPricePerMillion: 15.0  // $15 / 1M tokens
        ),
        .openai: Pricing(
            inputPricePerMillion: 5.0,   // GPT-4o 定价
            outputPricePerMillion: 15.0
        ),
        .gemini: Pricing(
            inputPricePerMillion: 1.25,  // Gemini Pro 定价
            outputPricePerMillion: 5.0
        ),
        .appleIntelligence: Pricing(
            inputPricePerMillion: 0,     // 本地免费
            outputPricePerMillion: 0
        )
    ]

    private init() {
        // 加载历史记录
        loadRecords()
    }

    // MARK: - Public Methods

    /// 记录一次 API 调用
    func recordUsage(
        provider: APIProvider,
        operation: OperationType,
        inputTokens: Int,
        outputTokens: Int
    ) {
        let record = UsageRecord(
            provider: provider,
            operation: operation,
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            timestamp: Date()
        )

        usageRecords.append(record)
        saveRecords()

        print("💰 成本追踪: \(provider.displayName) - 输入 \(inputTokens) tokens, 输出 \(outputTokens) tokens")
    }

    /// 获取统计信息（指定时间范围）
    func getStatistics(from startDate: Date, to endDate: Date) -> UsageStatistics {
        let filteredRecords = usageRecords.filter { record in
            record.timestamp >= startDate && record.timestamp <= endDate
        }

        return calculateStatistics(for: filteredRecords)
    }

    /// 获取本月统计
    func getCurrentMonthStatistics() -> UsageStatistics {
        let calendar = Calendar.current
        let now = Date()
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
        let endOfMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startOfMonth)!

        return getStatistics(from: startOfMonth, to: endOfMonth)
    }

    /// 获取今日统计
    func getTodayStatistics() -> UsageStatistics {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!

        return getStatistics(from: startOfDay, to: endOfDay)
    }

    /// 清除历史记录（保留最近 90 天）
    func cleanupOldRecords() {
        let calendar = Calendar.current
        guard let cutoffDate = calendar.date(byAdding: .day, value: -90, to: Date()) else {
            return
        }

        usageRecords.removeAll { $0.timestamp < cutoffDate }
        saveRecords()

        print("🧹 已清理 90 天前的成本记录")
    }

    // MARK: - Private Methods

    private func calculateStatistics(for records: [UsageRecord]) -> UsageStatistics {
        var statsByProvider: [APIProvider: ProviderStatistics] = [:]

        for provider in APIProvider.allCases {
            let providerRecords = records.filter { $0.provider == provider }

            let totalInputTokens = providerRecords.reduce(0) { $0 + $1.inputTokens }
            let totalOutputTokens = providerRecords.reduce(0) { $0 + $1.outputTokens }
            let totalTokens = totalInputTokens + totalOutputTokens

            let inputCost = calculateCost(
                tokens: totalInputTokens,
                pricePerMillion: pricing[provider]?.inputPricePerMillion ?? 0
            )
            let outputCost = calculateCost(
                tokens: totalOutputTokens,
                pricePerMillion: pricing[provider]?.outputPricePerMillion ?? 0
            )
            let totalCost = inputCost + outputCost

            statsByProvider[provider] = ProviderStatistics(
                provider: provider,
                callCount: providerRecords.count,
                totalInputTokens: totalInputTokens,
                totalOutputTokens: totalOutputTokens,
                totalTokens: totalTokens,
                inputCost: inputCost,
                outputCost: outputCost,
                totalCost: totalCost
            )
        }

        let totalCalls = records.count
        let totalCost = statsByProvider.values.reduce(0) { $0 + $1.totalCost }
        let totalTokens = statsByProvider.values.reduce(0) { $0 + $1.totalTokens }

        return UsageStatistics(
            totalCalls: totalCalls,
            totalTokens: totalTokens,
            totalCost: totalCost,
            byProvider: statsByProvider
        )
    }

    private func calculateCost(tokens: Int, pricePerMillion: Double) -> Double {
        return Double(tokens) / 1_000_000 * pricePerMillion
    }

    // MARK: - Persistence

    private var recordsFileURL: URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsPath.appendingPathComponent("cost_records.json")
    }

    private func saveRecords() {
        do {
            let data = try JSONEncoder().encode(usageRecords)
            try data.write(to: recordsFileURL)
        } catch {
            print("❌ 保存成本记录失败: \(error.localizedDescription)")
        }
    }

    private func loadRecords() {
        do {
            let data = try Data(contentsOf: recordsFileURL)
            usageRecords = try JSONDecoder().decode([UsageRecord].self, from: data)
            print("✅ 已加载 \(usageRecords.count) 条成本记录")
        } catch {
            // 文件不存在或解析失败，使用空数组
            usageRecords = []
        }
    }
}

// MARK: - Data Structures

/// 单次使用记录
struct UsageRecord: Codable {
    let id: UUID
    let provider: APIProvider
    let operation: OperationType
    let inputTokens: Int
    let outputTokens: Int
    let timestamp: Date

    init(
        id: UUID = UUID(),
        provider: APIProvider,
        operation: OperationType,
        inputTokens: Int,
        outputTokens: Int,
        timestamp: Date
    ) {
        self.id = id
        self.provider = provider
        self.operation = operation
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.timestamp = timestamp
    }
}

/// 操作类型
enum OperationType: String, Codable {
    case foodRecognition = "food_recognition"        // 食物识别
    case insightGeneration = "insight_generation"    // 建议生成
    case conversation = "conversation"               // 对话
    case summarization = "summarization"             // 摘要生成
    case weeklyReport = "weekly_report"              // 周报生成

    var displayName: String {
        switch self {
        case .foodRecognition: return "食物识别"
        case .insightGeneration: return "建议生成"
        case .conversation: return "对话"
        case .summarization: return "摘要生成"
        case .weeklyReport: return "周报生成"
        }
    }
}

/// 定价信息
struct Pricing {
    let inputPricePerMillion: Double   // 输入价格（$/1M tokens）
    let outputPricePerMillion: Double  // 输出价格（$/1M tokens）
}

/// 提供商统计
struct ProviderStatistics {
    let provider: APIProvider
    let callCount: Int
    let totalInputTokens: Int
    let totalOutputTokens: Int
    let totalTokens: Int
    let inputCost: Double
    let outputCost: Double
    let totalCost: Double
}

/// 使用统计
struct UsageStatistics {
    let totalCalls: Int
    let totalTokens: Int
    let totalCost: Double
    let byProvider: [APIProvider: ProviderStatistics]

    var formattedCost: String {
        return String(format: "$%.4f", totalCost)
    }

    var averageCostPerCall: Double {
        guard totalCalls > 0 else { return 0 }
        return totalCost / Double(totalCalls)
    }

    var formattedAverageCost: String {
        return String(format: "$%.4f", averageCostPerCall)
    }
}
