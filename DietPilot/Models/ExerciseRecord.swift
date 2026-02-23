//
//  ExerciseRecord.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import Foundation
import SwiftData

enum ExerciseType: String, Codable, CaseIterable {
    case running        = "running"
    case cycling        = "cycling"
    case swimming       = "swimming"
    case weightTraining = "weightTraining"
    case yoga           = "yoga"
    case walking        = "walking"
    case hiit           = "hiit"
    case other          = "other"

    var displayName: String {
        switch self {
        case .running:        return "跑步"
        case .cycling:        return "骑行"
        case .swimming:       return "游泳"
        case .weightTraining: return "力量训练"
        case .yoga:           return "瑜伽"
        case .walking:        return "步行"
        case .hiit:           return "HIIT"
        case .other:          return "其他"
        }
    }

    var systemImageName: String {
        switch self {
        case .running:        return "figure.run"
        case .cycling:        return "figure.outdoor.cycle"
        case .swimming:       return "figure.pool.swim"
        case .weightTraining: return "dumbbell.fill"
        case .yoga:           return "figure.yoga"
        case .walking:        return "figure.walk"
        case .hiit:           return "bolt.heart.fill"
        case .other:          return "figure.mixed.cardio"
        }
    }

    // MET 值（代谢当量），用于估算热量消耗：热量 = MET × 体重(kg) × 时间(h)
    var met: Double {
        switch self {
        case .running:        return 9.8
        case .cycling:        return 7.5
        case .swimming:       return 8.0
        case .weightTraining: return 5.0
        case .yoga:           return 3.0
        case .walking:        return 3.5
        case .hiit:           return 12.0
        case .other:          return 5.0
        }
    }
}

@Model
final class ExerciseRecord {
    var exerciseType: String = ExerciseType.other.rawValue
    var customName: String = ""
    var durationMinutes: Int = 30
    var caloriesBurned: Double = 0.0
    var date: Date = Date()
    var note: String = ""

    init() {}

    var exerciseTypeEnum: ExerciseType {
        ExerciseType(rawValue: exerciseType) ?? .other
    }

    var displayName: String {
        exerciseTypeEnum == .other && !customName.isEmpty ? customName : exerciseTypeEnum.displayName
    }
}

// MARK: - Context Extensions

extension ExerciseRecord {
    /// 转换为 Context 摘要
    func toContextSummary() -> String {
        return "\(displayName) \(durationMinutes)分钟, 消耗 \(Int(caloriesBurned)) kcal"
    }
}

extension Array where Element == ExerciseRecord {
    /// 每日运动汇总
    struct ExerciseSummary {
        let totalDuration: Int
        let totalCaloriesBurned: Double
        let exerciseCount: Int

        func toContextString() -> String {
            return "运动 \(exerciseCount) 次, 共 \(totalDuration) 分钟, 消耗 \(Int(totalCaloriesBurned)) kcal"
        }
    }

    /// 计算每日汇总
    func dailySummary() -> ExerciseSummary {
        return ExerciseSummary(
            totalDuration: reduce(0) { $0 + $1.durationMinutes },
            totalCaloriesBurned: reduce(0.0) { $0 + $1.caloriesBurned },
            exerciseCount: count
        )
    }

    /// 生成 Context 摘要
    func toContextString() -> String {
        let summary = dailySummary()
        return summary.toContextString()
    }
}
