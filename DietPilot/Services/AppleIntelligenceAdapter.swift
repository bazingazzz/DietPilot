//
//  AppleIntelligenceAdapter.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import UIKit
import Vision
import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// MARK: - Foundation Models 结构化输出

#if canImport(FoundationModels)
@available(iOS 26.0, *)
@Generable(description: "从图像分类标签推理出的食物营养分析结果，基于中国常见饮食")
struct FoodAnalysis {
    @Guide(description: "食物的中文名称，尽量具体，如「番茄炒蛋」而非「蔬菜」")
    var foodName: String

    @Guide(description: "估算的每份热量，单位 kcal，基于中国常见份量")
    var calories: Double

    @Guide(description: "蛋白质含量，单位 g")
    var protein: Double

    @Guide(description: "脂肪含量，单位 g")
    var fat: Double

    @Guide(description: "碳水化合物含量，单位 g")
    var carbohydrate: Double

    @Guide(description: "份量描述，如「约一碗(200g)」或「约一盘(150g)」")
    var servingDescription: String
}
#endif

// MARK: - Apple Intelligence 本地识别适配器

/// Vision Framework（看图）+ Foundation Models（推理）组合方案
/// iOS 26+ 使用 Foundation Models 进行智能推理
/// 低版本降级到本地营养数据库匹配
actor AppleIntelligenceAdapter: VisionServiceProtocol {

    let provider: APIProvider = .appleIntelligence
    private let config: APIConfiguration

    init(config: APIConfiguration) {
        self.config = config
    }

    // MARK: - VisionServiceProtocol

    func recognize(image: UIImage) async throws -> FoodRecognitionResult {
        // Step 1: Vision Framework 识别图片标签
        let classifications = try await classifyImage(image)
        let topConfidence = Double(classifications.first?.confidence ?? 0)

        // Step 2: 尝试使用 Foundation Models 进行智能推理
        if #available(iOS 26.0, *) {
            do {
                return try await recognizeWithFoundationModels(
                    classifications: classifications,
                    topConfidence: topConfidence
                )
            } catch {
                // Foundation Models 不可用，降级到本地数据库
                return await matchNutritionData(from: classifications)
            }
        } else {
            // iOS 26 以下，使用本地数据库
            return await matchNutritionData(from: classifications)
        }
    }

    func testConnection() async throws -> Bool {
        return true
    }

    // MARK: - Foundation Models 智能推理 (iOS 26+)

    #if canImport(FoundationModels)
    @available(iOS 26.0, *)
    private func recognizeWithFoundationModels(
        classifications: [VNClassificationObservation],
        topConfidence: Double
    ) async throws -> FoodRecognitionResult {
        // 提取前 15 个标签（增加覆盖范围以获取更多上下文）
        let topLabels = classifications.prefix(15).map {
            "\($0.identifier) (\(String(format: "%.1f%%", $0.confidence * 100)))"
        }.joined(separator: ", ")

        // 提取高置信度食物相关标签
        let foodRelatedLabels = classifications.prefix(15)
            .filter { $0.confidence > 0.05 }
            .map { $0.identifier }
            .joined(separator: ", ")

        let session = LanguageModelSession()
        let prompt = """
        你是一个食物营养分析专家，擅长中国饮食文化。

        图像分类系统识别到以下标签（按置信度排序）:
        \(topLabels)

        高置信度关键标签: \(foodRelatedLabels)

        请根据这些标签**综合推理**最可能的食物:

        分析规则:
        1. 综合考虑多个标签的组合含义，不要只看第一个标签
           - 例如 "bowl" + "rice" + "vegetable" → 可能是「蔬菜盖饭」
           - "plate" + "meat" + "sauce" → 可能是「红烧肉」
           - "bowl" + "noodle" + "soup" → 可能是「汤面」
        2. 优先考虑中国常见菜肴和食物
        3. 营养数据基于中国人的常见一份份量估算
        4. 如果标签中有容器类词汇(bowl, plate, cup)，结合食材标签推断
        5. 热量、蛋白质、脂肪、碳水必须是合理的正数

        请给出最可能的食物名称（中文）和每份营养成分估算。
        """

        let response = try await session.respond(
            to: prompt,
            generating: FoodAnalysis.self
        )
        let analysis = response.content

        // 验证营养数据合理性
        let calories = max(analysis.calories, 10)
        let protein = max(analysis.protein, 0)
        let fat = max(analysis.fat, 0)
        let carb = max(analysis.carbohydrate, 0)

        return FoodRecognitionResult(
            foodName: analysis.foodName,
            calories: calories,
            protein: protein,
            fat: fat,
            carbohydrate: carb,
            confidence: topConfidence,
            description: analysis.servingDescription
        )
    }
    #endif

    // MARK: - Vision Framework 图像分类

    private func classifyImage(_ image: UIImage) async throws -> [VNClassificationObservation] {
        guard let ciImage = CIImage(image: image) else {
            throw VisionServiceError.imageEncodingFailed
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNClassifyImageRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: VisionServiceError.networkError(error))
                    return
                }

                guard let results = request.results as? [VNClassificationObservation] else {
                    continuation.resume(throwing: VisionServiceError.invalidResponse)
                    return
                }

                continuation.resume(returning: results)
            }

            let handler = VNImageRequestHandler(ciImage: ciImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: VisionServiceError.networkError(error))
            }
        }
    }

    // MARK: - 本地营养数据匹配（降级方案）

    private func matchNutritionData(from classifications: [VNClassificationObservation]) async -> FoodRecognitionResult {
        guard let topClassification = classifications.first else {
            return FoodRecognitionResult(
                foodName: "无法识别",
                calories: 0,
                protein: 0,
                fat: 0,
                carbohydrate: 0,
                confidence: 0,
                description: "请尝试重新拍摄或使用在线 AI 识别"
            )
        }

        let identifier = topClassification.identifier.lowercased()
        let confidence = Double(topClassification.confidence)

        // 多标签组合匹配：取前 5 个标签进行综合查找
        let topIdentifiers = classifications.prefix(5).map { $0.identifier.lowercased() }

        // 尝试多标签组合匹配
        if let nutrition = FoodNutritionDatabase.shared.multiMatch(identifiers: topIdentifiers) {
            return FoodRecognitionResult(
                foodName: nutrition.chineseName,
                calories: nutrition.calories,
                protein: nutrition.protein,
                fat: nutrition.fat,
                carbohydrate: nutrition.carbohydrate,
                confidence: confidence,
                description: "基于 Apple Vision 识别 · \(nutrition.servingSize)"
            )
        }

        // 精确匹配单标签
        if let nutrition = FoodNutritionDatabase.shared.lookup(identifier: identifier) {
            return FoodRecognitionResult(
                foodName: nutrition.chineseName,
                calories: nutrition.calories,
                protein: nutrition.protein,
                fat: nutrition.fat,
                carbohydrate: nutrition.carbohydrate,
                confidence: confidence,
                description: "基于 Apple Vision 识别 · \(nutrition.servingSize)"
            )
        }

        // 模糊匹配
        if let nutrition = FoodNutritionDatabase.shared.fuzzyMatch(query: identifier) {
            return FoodRecognitionResult(
                foodName: nutrition.chineseName,
                calories: nutrition.calories,
                protein: nutrition.protein,
                fat: nutrition.fat,
                carbohydrate: nutrition.carbohydrate,
                confidence: confidence * 0.8,
                description: "基于 Apple Vision 模糊匹配 · \(nutrition.servingSize)"
            )
        }

        // 通用估算
        return FoodRecognitionResult(
            foodName: translateToChinese(identifier),
            calories: 200,
            protein: 8,
            fat: 6,
            carbohydrate: 30,
            confidence: confidence * 0.6,
            description: "营养数据为估算值 · 建议手动调整"
        )
    }

    private func translateToChinese(_ english: String) -> String {
        let translations: [String: String] = [
            "rice": "米饭", "bread": "面包", "apple": "苹果",
            "banana": "香蕉", "chicken": "鸡肉", "beef": "牛肉",
            "pork": "猪肉", "fish": "鱼", "egg": "鸡蛋",
            "milk": "牛奶", "salad": "沙拉", "noodle": "面条",
            "pizza": "披萨", "burger": "汉堡", "sandwich": "三明治",
            "soup": "汤", "vegetable": "蔬菜", "fruit": "水果",
            "cake": "蛋糕", "cookie": "饼干", "coffee": "咖啡",
            "tea": "茶", "juice": "果汁", "corn": "玉米",
            "potato": "土豆", "tofu": "豆腐", "shrimp": "虾",
            "crab": "螃蟹", "sushi": "寿司", "dumpling": "饺子",
            "bowl": "碗装食物", "plate": "盘装食物",
        ]

        for (key, value) in translations {
            if english.contains(key) {
                return value
            }
        }

        return english.capitalized
    }
}

// MARK: - 食物营养数据库（扩展版）

class FoodNutritionDatabase {
    static let shared = FoodNutritionDatabase()

    private init() {}

    struct NutritionData {
        let identifier: String
        let keywords: [String]       // 额外关键词用于多标签匹配
        let chineseName: String
        let calories: Double
        let protein: Double
        let fat: Double
        let carbohydrate: Double
        let servingSize: String
    }

    // 预设常见食物数据库（扩展到 50+ 种）
    private let database: [NutritionData] = [
        // === 中式主食 ===
        NutritionData(identifier: "rice", keywords: ["bowl", "grain", "white"], chineseName: "白米饭", calories: 230, protein: 4.5, fat: 0.5, carbohydrate: 50, servingSize: "约一碗(200g)"),
        NutritionData(identifier: "noodle", keywords: ["bowl", "soup", "pasta"], chineseName: "面条", calories: 280, protein: 9, fat: 2, carbohydrate: 52, servingSize: "约一碗(200g)"),
        NutritionData(identifier: "bread", keywords: ["toast", "baked", "wheat"], chineseName: "面包", calories: 265, protein: 9, fat: 3.2, carbohydrate: 49, servingSize: "约2片(100g)"),
        NutritionData(identifier: "dumpling", keywords: ["dough", "wrap", "steamed"], chineseName: "饺子", calories: 240, protein: 10, fat: 8, carbohydrate: 30, servingSize: "约10个(200g)"),
        NutritionData(identifier: "bun", keywords: ["steamed", "dough", "white"], chineseName: "馒头", calories: 221, protein: 7, fat: 1.1, carbohydrate: 47, servingSize: "约1个(100g)"),
        NutritionData(identifier: "congee", keywords: ["porridge", "bowl", "rice"], chineseName: "白粥", calories: 46, protein: 1.1, fat: 0.1, carbohydrate: 10, servingSize: "约一碗(250ml)"),
        NutritionData(identifier: "fried_rice", keywords: ["rice", "wok", "fried"], chineseName: "蛋炒饭", calories: 350, protein: 10, fat: 12, carbohydrate: 48, servingSize: "约一盘(250g)"),

        // === 水果 ===
        NutritionData(identifier: "apple", keywords: ["fruit", "red", "green"], chineseName: "苹果", calories: 95, protein: 0.5, fat: 0.3, carbohydrate: 25, servingSize: "约1个中等大小(182g)"),
        NutritionData(identifier: "banana", keywords: ["fruit", "yellow"], chineseName: "香蕉", calories: 105, protein: 1.3, fat: 0.4, carbohydrate: 27, servingSize: "约1根(118g)"),
        NutritionData(identifier: "orange", keywords: ["fruit", "citrus"], chineseName: "橙子", calories: 62, protein: 1.2, fat: 0.2, carbohydrate: 15, servingSize: "约1个(131g)"),
        NutritionData(identifier: "strawberry", keywords: ["fruit", "berry", "red"], chineseName: "草莓", calories: 50, protein: 1, fat: 0.5, carbohydrate: 12, servingSize: "约8颗(150g)"),
        NutritionData(identifier: "grape", keywords: ["fruit", "berry", "vine"], chineseName: "葡萄", calories: 104, protein: 1.1, fat: 0.2, carbohydrate: 27, servingSize: "约一串(150g)"),
        NutritionData(identifier: "watermelon", keywords: ["fruit", "melon", "red"], chineseName: "西瓜", calories: 86, protein: 1.7, fat: 0.4, carbohydrate: 22, servingSize: "约2片(280g)"),
        NutritionData(identifier: "kiwi", keywords: ["fruit", "green"], chineseName: "猕猴桃", calories: 42, protein: 0.8, fat: 0.4, carbohydrate: 10, servingSize: "约1个(69g)"),
        NutritionData(identifier: "mango", keywords: ["fruit", "tropical", "yellow"], chineseName: "芒果", calories: 135, protein: 1.1, fat: 0.6, carbohydrate: 35, servingSize: "约1个(200g)"),

        // === 肉类 ===
        NutritionData(identifier: "chicken", keywords: ["poultry", "meat", "breast"], chineseName: "鸡肉", calories: 165, protein: 31, fat: 3.6, carbohydrate: 0, servingSize: "约一块(100g)"),
        NutritionData(identifier: "beef", keywords: ["meat", "steak", "red"], chineseName: "牛肉", calories: 250, protein: 26, fat: 15, carbohydrate: 0, servingSize: "约一块(100g)"),
        NutritionData(identifier: "pork", keywords: ["meat", "red"], chineseName: "猪肉", calories: 242, protein: 27, fat: 14, carbohydrate: 0, servingSize: "约一块(100g)"),
        NutritionData(identifier: "fish", keywords: ["seafood", "fillet"], chineseName: "鱼肉", calories: 206, protein: 22, fat: 12, carbohydrate: 0, servingSize: "约一条(150g)"),
        NutritionData(identifier: "shrimp", keywords: ["seafood", "prawn", "shellfish"], chineseName: "虾", calories: 85, protein: 18, fat: 1.2, carbohydrate: 0.2, servingSize: "约10只(100g)"),
        NutritionData(identifier: "lamb", keywords: ["meat", "red"], chineseName: "羊肉", calories: 294, protein: 25, fat: 21, carbohydrate: 0, servingSize: "约一块(100g)"),
        NutritionData(identifier: "duck", keywords: ["poultry", "meat"], chineseName: "鸭肉", calories: 337, protein: 19, fat: 28, carbohydrate: 0, servingSize: "约一块(100g)"),

        // === 蔬菜 ===
        NutritionData(identifier: "broccoli", keywords: ["vegetable", "green"], chineseName: "西兰花", calories: 55, protein: 4.5, fat: 0.6, carbohydrate: 11, servingSize: "约一份(160g)"),
        NutritionData(identifier: "tomato", keywords: ["vegetable", "red"], chineseName: "番茄", calories: 22, protein: 1.1, fat: 0.2, carbohydrate: 5, servingSize: "约1个(123g)"),
        NutritionData(identifier: "lettuce", keywords: ["vegetable", "green", "salad"], chineseName: "生菜", calories: 15, protein: 1.4, fat: 0.2, carbohydrate: 2.9, servingSize: "约一份(100g)"),
        NutritionData(identifier: "cucumber", keywords: ["vegetable", "green"], chineseName: "黄瓜", calories: 16, protein: 0.7, fat: 0.1, carbohydrate: 3.6, servingSize: "约1根(100g)"),
        NutritionData(identifier: "potato", keywords: ["vegetable", "starch", "root"], chineseName: "土豆", calories: 130, protein: 3, fat: 0.2, carbohydrate: 30, servingSize: "约1个(150g)"),
        NutritionData(identifier: "corn", keywords: ["vegetable", "grain", "yellow"], chineseName: "玉米", calories: 155, protein: 5, fat: 2, carbohydrate: 32, servingSize: "约1根(175g)"),
        NutritionData(identifier: "spinach", keywords: ["vegetable", "green", "leaf"], chineseName: "菠菜", calories: 23, protein: 2.9, fat: 0.4, carbohydrate: 3.6, servingSize: "约一份(100g)"),
        NutritionData(identifier: "carrot", keywords: ["vegetable", "orange", "root"], chineseName: "胡萝卜", calories: 41, protein: 0.9, fat: 0.2, carbohydrate: 10, servingSize: "约1根(100g)"),
        NutritionData(identifier: "cabbage", keywords: ["vegetable", "green", "leaf"], chineseName: "白菜", calories: 25, protein: 1.3, fat: 0.1, carbohydrate: 6, servingSize: "约一份(100g)"),
        NutritionData(identifier: "eggplant", keywords: ["vegetable", "purple"], chineseName: "茄子", calories: 25, protein: 1, fat: 0.2, carbohydrate: 6, servingSize: "约1根(100g)"),

        // === 蛋奶豆 ===
        NutritionData(identifier: "egg", keywords: ["fried", "scrambled", "boiled"], chineseName: "鸡蛋", calories: 78, protein: 6.3, fat: 5.3, carbohydrate: 0.6, servingSize: "约1个(50g)"),
        NutritionData(identifier: "milk", keywords: ["dairy", "white", "drink"], chineseName: "牛奶", calories: 150, protein: 8, fat: 8, carbohydrate: 12, servingSize: "约一杯(240ml)"),
        NutritionData(identifier: "yogurt", keywords: ["dairy", "fermented"], chineseName: "酸奶", calories: 100, protein: 6, fat: 1.5, carbohydrate: 17, servingSize: "约一杯(170g)"),
        NutritionData(identifier: "tofu", keywords: ["soy", "bean", "white"], chineseName: "豆腐", calories: 76, protein: 8, fat: 4.8, carbohydrate: 1.9, servingSize: "约一块(100g)"),
        NutritionData(identifier: "cheese", keywords: ["dairy", "yellow"], chineseName: "奶酪", calories: 113, protein: 7, fat: 9, carbohydrate: 0.4, servingSize: "约1片(28g)"),

        // === 快餐 / 西餐 ===
        NutritionData(identifier: "pizza", keywords: ["cheese", "baked", "dough"], chineseName: "披萨", calories: 285, protein: 12, fat: 10, carbohydrate: 36, servingSize: "约1大片(107g)"),
        NutritionData(identifier: "burger", keywords: ["bun", "meat", "fast_food"], chineseName: "汉堡", calories: 354, protein: 20, fat: 17, carbohydrate: 29, servingSize: "约1个(120g)"),
        NutritionData(identifier: "sandwich", keywords: ["bread", "meat", "cheese"], chineseName: "三明治", calories: 250, protein: 12, fat: 10, carbohydrate: 28, servingSize: "约1份"),
        NutritionData(identifier: "french_fries", keywords: ["potato", "fried", "crispy"], chineseName: "薯条", calories: 312, protein: 3.4, fat: 15, carbohydrate: 41, servingSize: "约中份(100g)"),
        NutritionData(identifier: "fried_chicken", keywords: ["chicken", "fried", "crispy"], chineseName: "炸鸡", calories: 320, protein: 22, fat: 20, carbohydrate: 13, servingSize: "约1块(120g)"),
        NutritionData(identifier: "hot_dog", keywords: ["sausage", "bread", "bun"], chineseName: "热狗", calories: 290, protein: 10, fat: 17, carbohydrate: 24, servingSize: "约1个"),

        // === 饮品 / 甜点 ===
        NutritionData(identifier: "coffee", keywords: ["drink", "cup", "brown"], chineseName: "咖啡(拿铁)", calories: 190, protein: 10, fat: 7, carbohydrate: 19, servingSize: "约一杯(350ml)"),
        NutritionData(identifier: "tea", keywords: ["drink", "cup", "green"], chineseName: "茶", calories: 2, protein: 0.5, fat: 0, carbohydrate: 0, servingSize: "约一杯(240ml)"),
        NutritionData(identifier: "juice", keywords: ["drink", "fruit", "orange"], chineseName: "果汁", calories: 112, protein: 1.7, fat: 0.5, carbohydrate: 26, servingSize: "约一杯(240ml)"),
        NutritionData(identifier: "cake", keywords: ["sweet", "baked", "dessert"], chineseName: "蛋糕", calories: 350, protein: 5, fat: 16, carbohydrate: 48, servingSize: "约1片(100g)"),
        NutritionData(identifier: "ice_cream", keywords: ["sweet", "frozen", "dessert"], chineseName: "冰淇淋", calories: 207, protein: 3.5, fat: 11, carbohydrate: 24, servingSize: "约一球(100g)"),
        NutritionData(identifier: "cookie", keywords: ["sweet", "baked", "biscuit"], chineseName: "饼干", calories: 140, protein: 1.6, fat: 7, carbohydrate: 18, servingSize: "约3块(30g)"),
        NutritionData(identifier: "chocolate", keywords: ["sweet", "cocoa", "candy"], chineseName: "巧克力", calories: 155, protein: 1.4, fat: 9.5, carbohydrate: 17, servingSize: "约1排(28g)"),

        // === 中式菜肴组合 ===
        NutritionData(identifier: "stir_fry", keywords: ["wok", "vegetable", "sauce"], chineseName: "炒菜", calories: 180, protein: 8, fat: 10, carbohydrate: 12, servingSize: "约一盘(200g)"),
        NutritionData(identifier: "soup", keywords: ["bowl", "liquid", "hot"], chineseName: "汤", calories: 80, protein: 5, fat: 3, carbohydrate: 8, servingSize: "约一碗(300ml)"),
        NutritionData(identifier: "salad", keywords: ["vegetable", "fresh", "green"], chineseName: "沙拉", calories: 120, protein: 3, fat: 7, carbohydrate: 12, servingSize: "约一份(200g)"),
        NutritionData(identifier: "sushi", keywords: ["rice", "fish", "seaweed"], chineseName: "寿司", calories: 250, protein: 9, fat: 3, carbohydrate: 46, servingSize: "约6个(180g)"),

        // === 坚果零食 ===
        NutritionData(identifier: "nuts", keywords: ["snack", "peanut", "almond"], chineseName: "坚果", calories: 170, protein: 5, fat: 15, carbohydrate: 6, servingSize: "约一把(28g)"),
        NutritionData(identifier: "chips", keywords: ["snack", "crispy", "fried"], chineseName: "薯片", calories: 152, protein: 2, fat: 10, carbohydrate: 15, servingSize: "约一份(28g)"),
    ]

    func lookup(identifier: String) -> NutritionData? {
        database.first { $0.identifier.lowercased() == identifier.lowercased() }
    }

    /// 多标签组合匹配：综合多个标签寻找最佳匹配
    func multiMatch(identifiers: [String]) -> NutritionData? {
        var bestMatch: NutritionData?
        var bestScore = 0

        for item in database {
            var score = 0

            // 主标识符精确匹配得 3 分
            if identifiers.contains(where: { $0 == item.identifier }) {
                score += 3
            }

            // 关键词匹配，每个匹配得 1 分
            for keyword in item.keywords {
                if identifiers.contains(where: { $0.contains(keyword) || keyword.contains($0) }) {
                    score += 1
                }
            }

            // 主标识符模糊匹配得 2 分
            if identifiers.contains(where: { $0.contains(item.identifier) || item.identifier.contains($0) }) {
                score += 2
            }

            if score > bestScore {
                bestScore = score
                bestMatch = item
            }
        }

        // 至少需要 2 分才返回
        return bestScore >= 2 ? bestMatch : nil
    }

    func fuzzyMatch(query: String) -> NutritionData? {
        let q = query.lowercased()
        return database.first { item in
            item.identifier.contains(q) || q.contains(item.identifier)
            || item.keywords.contains(where: { $0.contains(q) || q.contains($0) })
        }
    }
}
