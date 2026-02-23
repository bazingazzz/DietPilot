//
//  UserProfile.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import Foundation
import SwiftData

enum ActivityLevel: String, Codable, CaseIterable {
    case sedentary        = "sedentary"
    case lightlyActive    = "lightlyActive"
    case moderatelyActive = "moderatelyActive"
    case veryActive       = "veryActive"
    case extraActive      = "extraActive"

    var factor: Double {
        switch self {
        case .sedentary:        return 1.2
        case .lightlyActive:    return 1.375
        case .moderatelyActive: return 1.55
        case .veryActive:       return 1.725
        case .extraActive:      return 1.9
        }
    }

    var displayName: String {
        switch self {
        case .sedentary:        return "久坐（几乎不运动）"
        case .lightlyActive:    return "轻度活动（每周 1-3 次）"
        case .moderatelyActive: return "中度活动（每周 3-5 次）"
        case .veryActive:       return "高度活动（每周 6-7 次）"
        case .extraActive:      return "极度活动（体力劳动）"
        }
    }
}

enum DietGoal: String, Codable, CaseIterable {
    case loseFat    = "loseFat"
    case gainMuscle = "gainMuscle"
    case maintain   = "maintain"

    var displayName: String {
        switch self {
        case .loseFat:    return "减脂"
        case .gainMuscle: return "增肌"
        case .maintain:   return "维持体重"
        }
    }
}

enum Gender: String, Codable, CaseIterable {
    case male   = "male"
    case female = "female"

    var displayName: String {
        switch self {
        case .male:   return "男"
        case .female: return "女"
        }
    }
}

@Model
final class UserProfile {
    var name: String = ""
    var gender: String = Gender.male.rawValue
    var age: Int = 25
    var heightCm: Double = 170.0
    var weightKg: Double = 65.0
    var activityLevel: String = ActivityLevel.sedentary.rawValue
    var dietGoal: String = DietGoal.maintain.rawValue
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \DailyGoal.userProfile)
    var dailyGoals: [DailyGoal] = []

    init() {}

    var genderEnum: Gender {
        Gender(rawValue: gender) ?? .male
    }

    var activityLevelEnum: ActivityLevel {
        ActivityLevel(rawValue: activityLevel) ?? .sedentary
    }

    var dietGoalEnum: DietGoal {
        DietGoal(rawValue: dietGoal) ?? .maintain
    }
}

// MARK: - Context Extensions

extension UserProfile {
    /// 转换为 Context 格式
    func toContextString() -> String {
        let bmr = CalorieCalculator.bmr(
            gender: genderEnum,
            weightKg: weightKg,
            heightCm: heightCm,
            age: age
        )

        let tdee = CalorieCalculator.tdee(
            bmr: bmr,
            activityLevel: activityLevelEnum
        )

        return """
        年龄 \(age) 岁，\(genderEnum.displayName)，身高 \(Int(heightCm))cm，体重 \(String(format: "%.1f", weightKg))kg
        目标：\(dietGoalEnum.displayName)
        活动水平：\(activityLevelEnum.displayName)
        BMR: \(Int(bmr)) kcal/天，TDEE: \(Int(tdee)) kcal/天
        """
    }
}
