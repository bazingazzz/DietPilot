//
//  KeychainMigration.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import Foundation

/// Keychain 数据迁移工具
/// 将旧版本存储在 UserDefaults 中的敏感数据迁移到 Keychain
enum KeychainMigration {

    private static let migrationKey = "keychain_migration_v1_completed"

    /// 执行迁移（只会执行一次）
    static func migrateIfNeeded() {
        // 检查是否已经迁移过
        guard !UserDefaults.standard.bool(forKey: migrationKey) else {
            return
        }

        // 迁移 API Key
        migrateAPIKey()

        // 标记迁移已完成
        UserDefaults.standard.set(true, forKey: migrationKey)
    }

    /// 迁移 API Key 从 UserDefaults 到 Keychain
    private static func migrateAPIKey() {
        let oldKey = "claude_api_key"

        // 从 UserDefaults 读取旧数据
        guard let apiKey = UserDefaults.standard.string(forKey: oldKey),
              !apiKey.isEmpty else {
            return
        }

        // 保存到 Keychain
        KeychainService.saveAPIKey(apiKey)

        // 从 UserDefaults 中删除（安全考虑）
        UserDefaults.standard.removeObject(forKey: oldKey)

        print("✅ API Key 已迁移到 Keychain")
    }

    /// 重置迁移状态（仅用于测试）
    static func resetMigration() {
        UserDefaults.standard.removeObject(forKey: migrationKey)
    }
}
