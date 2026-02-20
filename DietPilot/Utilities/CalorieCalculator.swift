//
//  CalorieCalculator.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import Foundation

/// 热量与营养素计算工具（Mifflin-St Jeor 公式）
enum CalorieCalculator {

    // MARK: - BMR（基础代谢率）
    // 男：BMR = 10×体重(kg) + 6.25×身高(cm) - 5×年龄 + 5
    // 女：BMR = 10×体重(kg) + 6.25×身高(cm) - 5×年龄 - 161
    static func bmr(
        gender: Gender,
        weightKg: Double,
        heightCm: Double,
        age: Int
    ) -> Double {
        let base = 10 * weightKg + 6.25 * heightCm - 5 * Double(age)
        switch gender {
        case .male:   return base + 5
        case .female: return base - 161
        }
    }

    // MARK: - TDEE（总日常能量消耗）
    static func tdee(bmr: Double, activityLevel: ActivityLevel) -> Double {
        bmr * activityLevel.factor
    }

    // MARK: - 每日热量目标
    static func dailyCalorieTarget(tdee: Double, goal: DietGoal) -> Double {
        switch goal {
        case .loseFat:    return max(1200, tdee - 500)
        case .gainMuscle: return tdee + 300
        case .maintain:   return tdee
        }
    }

    // MARK: - 三大营养素目标
    struct MacroTargets {
        let proteinG: Double
        let fatG: Double
        let carbG: Double
        let calorieTarget: Double
    }

    static func macroTargets(calorieTarget: Double, goal: DietGoal) -> MacroTargets {
        let proteinRatio: Double
        let fatRatio: Double
        let carbRatio: Double
        switch goal {
        case .loseFat:    (proteinRatio, fatRatio, carbRatio) = (0.35, 0.25, 0.40)
        case .gainMuscle: (proteinRatio, fatRatio, carbRatio) = (0.30, 0.25, 0.45)
        case .maintain:   (proteinRatio, fatRatio, carbRatio) = (0.25, 0.30, 0.45)
        }
        return MacroTargets(
            proteinG:      (calorieTarget * proteinRatio) / 4,
            fatG:          (calorieTarget * fatRatio) / 9,
            carbG:         (calorieTarget * carbRatio) / 4,
            calorieTarget: calorieTarget
        )
    }

    // MARK: - 运动消耗估算（MET 公式）
    // 消耗热量(kcal) = MET × 体重(kg) × 时长(h)
    static func estimatedCaloriesBurned(
        exerciseType: ExerciseType,
        durationMinutes: Int,
        weightKg: Double
    ) -> Double {
        let hours = Double(durationMinutes) / 60.0
        return exerciseType.met * weightKg * hours
    }

    // MARK: - 基于 UserProfile 生成每日目标
    static func generateDailyGoal(from profile: UserProfile) -> (
        calorieTarget: Double,
        proteinTarget: Double,
        fatTarget: Double,
        carbTarget: Double,
        exerciseCalorieTarget: Double
    ) {
        let bmrValue = bmr(
            gender: profile.genderEnum,
            weightKg: profile.weightKg,
            heightCm: profile.heightCm,
            age: profile.age
        )
        let tdeeValue = tdee(bmr: bmrValue, activityLevel: profile.activityLevelEnum)
        let calTarget = dailyCalorieTarget(tdee: tdeeValue, goal: profile.dietGoalEnum)
        let macros = macroTargets(calorieTarget: calTarget, goal: profile.dietGoalEnum)

        let exerciseTarget: Double
        switch profile.dietGoalEnum {
        case .loseFat:    exerciseTarget = 400
        case .gainMuscle: exerciseTarget = 300
        case .maintain:   exerciseTarget = 250
        }

        return (calTarget, macros.proteinG, macros.fatG, macros.carbG, exerciseTarget)
    }

    // MARK: - BMI 计算
    static func bmi(weightKg: Double, heightCm: Double) -> Double {
        let heightM = heightCm / 100.0
        guard heightM > 0 else { return 0 }
        return weightKg / (heightM * heightM)
    }

    static func bmiCategory(bmi: Double) -> String {
        switch bmi {
        case ..<18.5: return "偏瘦"
        case 18.5..<24.0: return "正常"
        case 24.0..<28.0: return "超重"
        default: return "肥胖"
        }
    }
}
