//
//  FoodEntry.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import Foundation
import SwiftData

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

    init() {}

    var mealTypeEnum: MealType {
        MealType(rawValue: mealType) ?? .breakfast
    }

    var calculatedCalories: Double {
        protein * 4 + carbohydrate * 4 + fat * 9
    }
}
