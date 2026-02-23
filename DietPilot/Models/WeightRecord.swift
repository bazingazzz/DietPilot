//
//  WeightRecord.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import Foundation
import SwiftData

@Model
final class WeightRecord {
    var weightKg: Double = 0.0
    var bodyFatPercentage: Double? = nil
    var date: Date = Date()
    var note: String = ""

    init() {}
}

// MARK: - Context Extensions

extension WeightRecord {
    /// 转换为 Context 摘要
    func toContextSummary() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M月d日"
        let dateString = formatter.string(from: date)

        if let bodyFat = bodyFatPercentage {
            return "\(dateString): \(String(format: "%.1f", weightKg))kg, 体脂率 \(String(format: "%.1f", bodyFat))%"
        } else {
            return "\(dateString): \(String(format: "%.1f", weightKg))kg"
        }
    }
}

extension Array where Element == WeightRecord {
    /// 体重变化趋势
    struct WeightTrend {
        let latestWeight: Double
        let changeFromFirst: Double  // 相对于第一条记录的变化
        let recordCount: Int

        func toContextString() -> String {
            let changeText = changeFromFirst >= 0
                ? "增加 \(String(format: "%.1f", changeFromFirst))kg"
                : "减少 \(String(format: "%.1f", abs(changeFromFirst)))kg"

            return "最新体重 \(String(format: "%.1f", latestWeight))kg, \(changeText) (共 \(recordCount) 条记录)"
        }
    }

    /// 计算体重趋势
    func weightTrend() -> WeightTrend? {
        guard let first = first, let last = last else { return nil }

        return WeightTrend(
            latestWeight: last.weightKg,
            changeFromFirst: last.weightKg - first.weightKg,
            recordCount: count
        )
    }

    /// 生成 Context 摘要
    func toContextString() -> String {
        guard let trend = weightTrend() else {
            return "暂无体重记录"
        }
        return trend.toContextString()
    }
}
