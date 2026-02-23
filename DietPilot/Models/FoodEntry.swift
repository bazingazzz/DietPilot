//
//  FoodEntry.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import Foundation
import SwiftData
import UIKit

enum MealType: String, Codable, CaseIterable {
    case breakfast = "breakfast"
    case lunch     = "lunch"
    case dinner    = "dinner"
    case snack     = "snack"

    var displayName: String {
        switch self {
        case .breakfast: return "早餐"
        case .lunch:     return "午餐"
        case .dinner:    return "晚餐"
        case .snack:     return "加餐"
        }
    }

    var sortOrder: Int {
        switch self {
        case .breakfast: return 0
        case .lunch:     return 1
        case .dinner:    return 2
        case .snack:     return 3
        }
    }

    var systemImageName: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch:     return "sun.max.fill"
        case .dinner:    return "moon.fill"
        case .snack:     return "leaf.fill"
        }
    }
}

@Model
final class FoodEntry {
    var foodName: String = ""
    var calories: Double = 0.0
    var protein: Double = 0.0
    var fat: Double = 0.0
    var carbohydrate: Double = 0.0
    var mealType: String = MealType.breakfast.rawValue
    var date: Date = Date()
    var note: String = ""
    var servingWeight: Double = 100.0
    @Attribute(.externalStorage) var imageData: Data? = nil

    init() {}

    var thumbnailImage: UIImage? {
        guard let data = imageData else { return nil }
        return UIImage(data: data)
    }

    var mealTypeEnum: MealType {
        MealType(rawValue: mealType) ?? .breakfast
    }

    var calculatedCalories: Double {
        protein * 4 + carbohydrate * 4 + fat * 9
    }
}

// MARK: - Context Extensions

extension FoodEntry {
    /// 转换为简洁的 Context 摘要
    func toContextSummary() -> String {
        return "\(mealTypeEnum.displayName): \(foodName), \(Int(calories)) kcal, P\(Int(protein))g/F\(Int(fat))g/C\(Int(carbohydrate))g"
    }

    /// 转换为详细的 Context 描述
    func toContextDetail() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let timeString = formatter.string(from: date)

        return """
        [\(timeString)] \(mealTypeEnum.displayName) - \(foodName)
        热量: \(Int(calories)) kcal
        营养素: 蛋白质 \(Int(protein))g, 脂肪 \(Int(fat))g, 碳水 \(Int(carbohydrate))g
        """
    }
}

// MARK: - Array Extensions

extension Array where Element == FoodEntry {
    /// 每日营养汇总
    struct NutritionSummary {
        let totalCalories: Double
        let totalProtein: Double
        let totalFat: Double
        let totalCarbohydrate: Double
        let mealCount: Int

        func toContextString() -> String {
            return "总计: \(Int(totalCalories)) kcal, P\(Int(totalProtein))g/F\(Int(totalFat))g/C\(Int(totalCarbohydrate))g, 记录 \(mealCount) 餐"
        }
    }

    /// 计算每日汇总
    func dailySummary() -> NutritionSummary {
        return NutritionSummary(
            totalCalories: reduce(0.0) { $0 + $1.calories },
            totalProtein: reduce(0.0) { $0 + $1.protein },
            totalFat: reduce(0.0) { $0 + $1.fat },
            totalCarbohydrate: reduce(0.0) { $0 + $1.carbohydrate },
            mealCount: count
        )
    }

    /// 生成 Context 摘要
    func toContextString() -> String {
        let summary = dailySummary()
        return summary.toContextString()
    }
}
