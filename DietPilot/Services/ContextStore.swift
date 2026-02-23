//
//  ContextStore.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation
import SwiftData

/// Context 快照存储管理器
actor ContextStore {

    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Public Methods

    /// 保存 Context 快照
    /// - Parameters:
    ///   - context: Context 内容
    ///   - scenario: 场景类型
    ///   - tokenCount: Token 数量
    /// - Returns: 快照 ID
    func saveSnapshot(
        context: String,
        scenario: ContextScenario,
        tokenCount: Int
    ) -> String {
        let snapshot = ContextSnapshot(
            date: Date(),
            scenarioType: scenario.rawValue,
            compressedContext: context,
            tokenCount: tokenCount,
            validUntil: Date().addingTimeInterval(
                TimeInterval(scenario.defaultValidityHours * 3600)
            )
        )

        modelContext.insert(snapshot)
        try? modelContext.save()

        return snapshot.id.uuidString
    }

    /// 获取有效的快照
    /// - Parameters:
    ///   - scenario: 场景类型
    ///   - maxAge: 最大年龄（小时），nil 表示使用场景默认值
    /// - Returns: 快照（如果存在且有效）
    func getValidSnapshot(
        for scenario: ContextScenario,
        maxAge: Int? = nil
    ) async -> ContextSnapshot? {
        let descriptor = FetchDescriptor<ContextSnapshot>(
            predicate: #Predicate { snapshot in
                snapshot.scenarioType == scenario.rawValue
            },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )

        guard let snapshot = try? modelContext.fetch(descriptor).first else {
            return nil
        }

        // 检查是否仍然有效
        if snapshot.isValid {
            // 如果指定了 maxAge，还需要检查创建时间
            if let maxAge = maxAge {
                let ageInHours = Date().timeIntervalSince(snapshot.date) / 3600
                if ageInHours > Double(maxAge) {
                    return nil
                }
            }
            return snapshot
        }

        return nil
    }

    /// 清理过期快照
    func cleanupExpiredSnapshots() async {
        let descriptor = FetchDescriptor<ContextSnapshot>()

        guard let snapshots = try? modelContext.fetch(descriptor) else {
            return
        }

        let expiredSnapshots = snapshots.filter { $0.isExpired }

        for snapshot in expiredSnapshots {
            modelContext.delete(snapshot)
        }

        try? modelContext.save()

        if !expiredSnapshots.isEmpty {
            print("🗑️ 已清理 \(expiredSnapshots.count) 个过期的 Context 快照")
        }
    }

    /// 清理所有快照（用于重置）
    func cleanupAllSnapshots() async {
        let descriptor = FetchDescriptor<ContextSnapshot>()

        guard let snapshots = try? modelContext.fetch(descriptor) else {
            return
        }

        for snapshot in snapshots {
            modelContext.delete(snapshot)
        }

        try? modelContext.save()

        print("🗑️ 已清理所有 Context 快照")
    }

    /// 获取快照统计信息
    func getStatistics() async -> SnapshotStatistics {
        let descriptor = FetchDescriptor<ContextSnapshot>()

        guard let snapshots = try? modelContext.fetch(descriptor) else {
            return SnapshotStatistics(
                totalCount: 0,
                validCount: 0,
                expiredCount: 0,
                totalTokens: 0,
                estimatedCost: 0
            )
        }

        let validSnapshots = snapshots.filter { $0.isValid }
        let expiredSnapshots = snapshots.filter { $0.isExpired }
        let totalTokens = snapshots.reduce(0) { $0 + $1.tokenCount }
        let estimatedCost = snapshots.reduce(0.0) { $0 + $1.estimatedCost }

        return SnapshotStatistics(
            totalCount: snapshots.count,
            validCount: validSnapshots.count,
            expiredCount: expiredSnapshots.count,
            totalTokens: totalTokens,
            estimatedCost: estimatedCost
        )
    }
}

// MARK: - Statistics

struct SnapshotStatistics {
    let totalCount: Int
    let validCount: Int
    let expiredCount: Int
    let totalTokens: Int
    let estimatedCost: Double

    var description: String {
        return """
        快照统计：
        - 总数：\(totalCount) 个
        - 有效：\(validCount) 个
        - 过期：\(expiredCount) 个
        - 总 Token：\(totalTokens)
        - 预估成本：$\(String(format: "%.4f", estimatedCost))
        """
    }
}
