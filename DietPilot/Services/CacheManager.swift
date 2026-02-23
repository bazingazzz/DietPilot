//
//  CacheManager.swift
//  DietPilot
//
//  Created by Claude Code on 2/22/26.
//

import Foundation

/// 缓存管理器 - 缓存常见问题的答案和 Context 快照
actor CacheManager {

    static let shared = CacheManager()

    // 内存缓存
    private var responseCache: [String: CachedResponse] = [:]
    private var contextCache: [String: CachedContext] = [:]

    // 缓存配置
    private let responseCacheDuration: TimeInterval = 3600  // 1 小时
    private let contextCacheDuration: TimeInterval = 1800   // 30 分钟
    private let maxCacheSize = 100

    private init() {
        // 定时清理过期缓存
        Task {
            await scheduleCleanup()
        }
    }

    // MARK: - Response Cache

    /// 缓存 LLM 响应
    func cacheResponse(key: String, response: String) {
        let cached = CachedResponse(
            response: response,
            timestamp: Date()
        )
        responseCache[key] = cached

        // 限制缓存大小
        if responseCache.count > maxCacheSize {
            removeOldestResponses()
        }

        print("💾 响应已缓存: \(key)")
    }

    /// 获取缓存的响应
    func getCachedResponse(key: String) -> String? {
        guard let cached = responseCache[key] else {
            return nil
        }

        // 检查是否过期
        if Date().timeIntervalSince(cached.timestamp) > responseCacheDuration {
            responseCache.removeValue(forKey: key)
            return nil
        }

        print("✅ 命中响应缓存: \(key)")
        return cached.response
    }

    /// 生成响应缓存键
    func generateResponseCacheKey(
        operation: String,
        parameters: [String: Any]
    ) -> String {
        // 使用操作类型 + 参数的哈希作为键
        let paramString = parameters.sorted { $0.key < $1.key }
            .map { "\($0.key)=\($0.value)" }
            .joined(separator: "&")

        return "\(operation):\(paramString.hashValue)"
    }

    // MARK: - Context Cache

    /// 缓存 Context
    func cacheContext(key: String, context: String) {
        let cached = CachedContext(
            context: context,
            timestamp: Date()
        )
        contextCache[key] = cached

        if contextCache.count > maxCacheSize {
            removeOldestContexts()
        }

        print("💾 Context 已缓存: \(key)")
    }

    /// 获取缓存的 Context
    func getCachedContext(key: String) -> String? {
        guard let cached = contextCache[key] else {
            return nil
        }

        if Date().timeIntervalSince(cached.timestamp) > contextCacheDuration {
            contextCache.removeValue(forKey: key)
            return nil
        }

        print("✅ 命中 Context 缓存: \(key)")
        return cached.context
    }

    /// 生成 Context 缓存键
    func generateContextCacheKey(
        userId: String,
        scenario: String,
        date: Date
    ) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd-HH"
        let dateString = dateFormatter.string(from: date)

        return "\(userId):\(scenario):\(dateString)"
    }

    // MARK: - Quick Answers Cache

    /// 缓存常见问题的快速答案
    func cacheQuickAnswer(question: String, answer: String) {
        let normalizedQuestion = normalizeQuestion(question)
        cacheResponse(key: "qa:\(normalizedQuestion)", response: answer)
    }

    /// 获取常见问题的快速答案
    func getQuickAnswer(question: String) -> String? {
        let normalizedQuestion = normalizeQuestion(question)
        return getCachedResponse(key: "qa:\(normalizedQuestion)")
    }

    /// 预填充常见问题答案
    func preloadCommonAnswers() {
        let commonQA: [(String, String)] = [
            ("今天我的热量目标是多少", "根据您的个人档案，您今天的热量目标是基于 BMR 和活动水平计算的。请在主界面查看具体数值。"),
            ("如何提高蛋白质摄入", "增加蛋白质摄入的方法：\n1. 多吃瘦肉（鸡胸肉、鱼肉）\n2. 增加豆制品（豆腐、豆浆）\n3. 补充乳制品（牛奶、酸奶）\n4. 适量食用鸡蛋\n5. 必要时可使用蛋白粉"),
            ("减脂期间可以吃零食吗", "可以适量吃健康零食：\n✅ 推荐：水果、坚果（10-15g/天）、希腊酸奶、蔬菜棒\n❌ 避免：薯片、糖果、饼干、含糖饮料\n\n关键是控制总热量在目标范围内。"),
            ("怎样突破减肥平台期", "突破平台期的方法：\n1. 调整热量摄入（减少 100-200 kcal）\n2. 改变运动强度或类型\n3. 增加蛋白质比例\n4. 改善睡眠质量\n5. 检查是否有隐形热量（调味料、饮料）\n6. 耐心等待（平台期通常 2-4 周）"),
            ("运动前后应该吃什么", "运动前（1-2 小时）：\n- 复合碳水：燕麦、香蕉、全麦面包\n- 少量蛋白质\n\n运动后（30 分钟内）：\n- 快速碳水 + 蛋白质：香蕉 + 蛋白粉\n- 或正餐：鸡胸肉 + 米饭 + 蔬菜")
        ]

        for (question, answer) in commonQA {
            cacheQuickAnswer(question: question, answer: answer)
        }

        print("✅ 已预加载 \(commonQA.count) 个常见问答")
    }

    // MARK: - Cache Management

    /// 清理过期缓存
    func cleanupExpiredCache() {
        let now = Date()

        // 清理过期响应
        let expiredResponses = responseCache.filter { _, cached in
            now.timeIntervalSince(cached.timestamp) > responseCacheDuration
        }
        for key in expiredResponses.keys {
            responseCache.removeValue(forKey: key)
        }

        // 清理过期 Context
        let expiredContexts = contextCache.filter { _, cached in
            now.timeIntervalSince(cached.timestamp) > contextCacheDuration
        }
        for key in expiredContexts.keys {
            contextCache.removeValue(forKey: key)
        }

        if !expiredResponses.isEmpty || !expiredContexts.isEmpty {
            print("🧹 已清理 \(expiredResponses.count) 个过期响应, \(expiredContexts.count) 个过期 Context")
        }
    }

    /// 清空所有缓存
    func clearAllCache() {
        responseCache.removeAll()
        contextCache.removeAll()
        print("🗑️ 所有缓存已清空")
    }

    /// 获取缓存统计
    func getCacheStatistics() -> CacheStatistics {
        return CacheStatistics(
            responseCacheCount: responseCache.count,
            contextCacheCount: contextCache.count,
            totalCacheSize: responseCache.count + contextCache.count
        )
    }

    // MARK: - Private Methods

    private func normalizeQuestion(_ question: String) -> String {
        // 移除标点、转小写、去除多余空格
        let normalized = question
            .lowercased()
            .replacingOccurrences(of: "[？?！!。.，,]", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return normalized
    }

    private func removeOldestResponses() {
        // 移除最旧的 10% 缓存
        let removeCount = max(1, responseCache.count / 10)
        let sorted = responseCache.sorted { $0.value.timestamp < $1.value.timestamp }

        for i in 0..<min(removeCount, sorted.count) {
            responseCache.removeValue(forKey: sorted[i].key)
        }
    }

    private func removeOldestContexts() {
        let removeCount = max(1, contextCache.count / 10)
        let sorted = contextCache.sorted { $0.value.timestamp < $1.value.timestamp }

        for i in 0..<min(removeCount, sorted.count) {
            contextCache.removeValue(forKey: sorted[i].key)
        }
    }

    private func scheduleCleanup() async {
        // 每 10 分钟清理一次过期缓存
        while true {
            try? await Task.sleep(nanoseconds: 600_000_000_000)  // 10 分钟
            await cleanupExpiredCache()
        }
    }
}

// MARK: - Data Structures

struct CachedResponse {
    let response: String
    let timestamp: Date
}

struct CachedContext {
    let context: String
    let timestamp: Date
}

struct CacheStatistics {
    let responseCacheCount: Int
    let contextCacheCount: Int
    let totalCacheSize: Int

    var description: String {
        return """
        缓存统计：
        - 响应缓存：\(responseCacheCount) 条
        - Context 缓存：\(contextCacheCount) 条
        - 总计：\(totalCacheSize) 条
        """
    }
}
