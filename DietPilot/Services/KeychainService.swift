//
//  KeychainService.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import Foundation
import Security

/// Keychain 安全存储服务
/// 用于存储敏感信息（如 API Key、Token 等）
enum KeychainService {

    // MARK: - 错误类型

    enum KeychainError: LocalizedError {
        case itemNotFound
        case duplicateItem
        case unexpectedStatus(OSStatus)
        case encodingError

        var errorDescription: String? {
            switch self {
            case .itemNotFound:
                return "未找到存储的数据"
            case .duplicateItem:
                return "数据已存在"
            case .unexpectedStatus(let status):
                return "Keychain 操作失败（状态码: \(status)）"
            case .encodingError:
                return "数据编码失败"
            }
        }
    }

    // MARK: - 公开方法
    // 注意：所有方法都是线程安全的，Keychain Services API 内部已处理同步

    /// 保存字符串到 Keychain（线程安全）
    /// - Parameters:
    ///   - value: 要保存的字符串
    ///   - key: 存储的键名
    ///   - service: 服务标识符（默认为 Bundle ID）
    nonisolated static func save(_ value: String, forKey key: String, service: String = defaultService) throws {
        guard let data = value.data(using: .utf8) else {
            throw KeychainError.encodingError
        }

        // 尝试更新已存在的项
        let updateQuery = buildQuery(key: key, service: service)
        let attributes: [String: Any] = [
            kSecValueData as String: data
        ]

        let updateStatus = SecItemUpdate(updateQuery as CFDictionary, attributes as CFDictionary)

        if updateStatus == errSecItemNotFound {
            // 如果不存在，则添加新项
            var addQuery = buildQuery(key: key, service: service)
            addQuery[kSecValueData as String] = data

            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)

            guard addStatus == errSecSuccess else {
                throw KeychainError.unexpectedStatus(addStatus)
            }
        } else if updateStatus != errSecSuccess {
            throw KeychainError.unexpectedStatus(updateStatus)
        }
    }

    /// 从 Keychain 读取字符串（线程安全）
    /// - Parameters:
    ///   - key: 存储的键名
    ///   - service: 服务标识符（默认为 Bundle ID）
    /// - Returns: 存储的字符串，如果不存在返回 nil
    nonisolated static func retrieve(forKey key: String, service: String = defaultService) -> String? {
        var query = buildQuery(key: key, service: service)
        query[kSecReturnData as String] = kCFBooleanTrue
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }

        return string
    }

    /// 从 Keychain 删除项（线程安全）
    /// - Parameters:
    ///   - key: 存储的键名
    ///   - service: 服务标识符（默认为 Bundle ID）
    nonisolated static func delete(forKey key: String, service: String = defaultService) throws {
        let query = buildQuery(key: key, service: service)
        let status = SecItemDelete(query as CFDictionary)

        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    /// 检查键是否存在（线程安全）
    /// - Parameters:
    ///   - key: 存储的键名
    ///   - service: 服务标识符（默认为 Bundle ID）
    /// - Returns: 是否存在
    nonisolated static func exists(forKey key: String, service: String = defaultService) -> Bool {
        retrieve(forKey: key, service: service) != nil
    }

    // MARK: - 私有方法

    /// 构建 Keychain 查询字典
    private nonisolated static func buildQuery(key: String, service: String) -> [String: Any] {
        return [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
    }

    /// 默认服务标识符（使用 Bundle ID）
    private nonisolated static var defaultService: String {
        Bundle.main.bundleIdentifier ?? "com.dietpilot.app"
    }
}

// MARK: - 便利扩展
// 注意：Keychain 操作本身是线程安全的，可以从任何线程调用

extension KeychainService {

    /// 保存 API Key（线程安全）
    nonisolated static func saveAPIKey(_ key: String) {
        try? save(key, forKey: "claude_api_key")
    }

    /// 读取 API Key（线程安全）
    nonisolated static func retrieveAPIKey() -> String? {
        retrieve(forKey: "claude_api_key")
    }

    /// 删除 API Key（线程安全）
    nonisolated static func deleteAPIKey() {
        try? delete(forKey: "claude_api_key")
    }

    /// 检查是否有 API Key（线程安全）
    nonisolated static func hasAPIKey() -> Bool {
        exists(forKey: "claude_api_key")
    }
}
