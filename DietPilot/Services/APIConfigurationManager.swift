//
//  APIConfigurationManager.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import Foundation
import Combine

/// API 配置管理器
/// 负责保存、读取和管理多个 API 提供商的配置
@MainActor
class APIConfigurationManager: ObservableObject {

    static let shared = APIConfigurationManager()

    // MARK: - Published Properties

    @Published var currentProvider: APIProvider = .claude
    @Published var configurations: [APIProvider: APIConfiguration] = [:]

    // MARK: - Constants

    private let currentProviderKey = "current_api_provider"
    private let configPrefix = "api_config_"

    // MARK: - Initialization

    private init() {
        loadConfigurations()
    }

    // MARK: - Current Configuration

    var currentConfiguration: APIConfiguration? {
        configurations[currentProvider]
    }

    func setCurrentProvider(_ provider: APIProvider) {
        currentProvider = provider
        UserDefaults.standard.set(provider.rawValue, forKey: currentProviderKey)
    }

    // MARK: - Configuration Management

    func saveConfiguration(_ config: APIConfiguration) {
        configurations[config.provider] = config

        // 保存非敏感配置到 UserDefaults
        let nonSensitiveConfig = NonSensitiveConfig(
            provider: config.provider,
            baseURL: config.baseURL,
            model: config.model,
            timeout: config.timeout,
            maxRetries: config.maxRetries
        )

        if let encoded = try? JSONEncoder().encode(nonSensitiveConfig) {
            UserDefaults.standard.set(encoded, forKey: configKey(for: config.provider))
        }

        // 保存 API Key 到 Keychain
        if !config.apiKey.isEmpty {
            KeychainService.saveAPIKey(config.apiKey, for: config.provider)
        }
    }

    func loadConfiguration(for provider: APIProvider) -> APIConfiguration? {
        // 从 UserDefaults 加载非敏感配置
        guard let data = UserDefaults.standard.data(forKey: configKey(for: provider)),
              let nonSensitiveConfig = try? JSONDecoder().decode(NonSensitiveConfig.self, from: data) else {
            return nil
        }

        // 从 Keychain 加载 API Key
        let apiKey = KeychainService.retrieveAPIKey(for: provider) ?? ""

        return APIConfiguration(
            provider: provider,
            apiKey: apiKey,
            baseURL: nonSensitiveConfig.baseURL,
            model: nonSensitiveConfig.model,
            timeout: nonSensitiveConfig.timeout,
            maxRetries: nonSensitiveConfig.maxRetries
        )
    }

    func deleteConfiguration(for provider: APIProvider) {
        configurations.removeValue(forKey: provider)
        UserDefaults.standard.removeObject(forKey: configKey(for: provider))
        KeychainService.deleteAPIKey(for: provider)
    }

    // MARK: - Load All Configurations

    private func loadConfigurations() {
        // 加载当前提供商
        if let providerString = UserDefaults.standard.string(forKey: currentProviderKey),
           let provider = APIProvider(rawValue: providerString) {
            currentProvider = provider
        }

        // 加载所有配置
        for provider in APIProvider.allCases {
            if let config = loadConfiguration(for: provider) {
                configurations[provider] = config
            }
        }
    }

    // MARK: - Validation

    func validateConfiguration(_ config: APIConfiguration) async -> Result<Bool, Error> {
        // TODO: 实际调用 API 测试连接
        // 这里先简单验证配置完整性
        guard config.isValid else {
            return .failure(NSError(
                domain: "APIConfigurationManager",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "配置不完整"]
            ))
        }

        return .success(true)
    }

    // MARK: - Helper

    private func configKey(for provider: APIProvider) -> String {
        "\(configPrefix)\(provider.rawValue)"
    }
}

// MARK: - Non-Sensitive Configuration

/// 非敏感配置（不包含 API Key）
private struct NonSensitiveConfig: Codable {
    let provider: APIProvider
    let baseURL: String
    let model: String
    let timeout: TimeInterval
    let maxRetries: Int
}

// MARK: - KeychainService Extension

extension KeychainService {

    /// 保存指定提供商的 API Key
    nonisolated static func saveAPIKey(_ key: String, for provider: APIProvider) {
        let keyName = "api_key_\(provider.rawValue)"
        try? save(key, forKey: keyName)
    }

    /// 读取指定提供商的 API Key
    nonisolated static func retrieveAPIKey(for provider: APIProvider) -> String? {
        let keyName = "api_key_\(provider.rawValue)"
        return retrieve(forKey: keyName)
    }

    /// 删除指定提供商的 API Key
    nonisolated static func deleteAPIKey(for provider: APIProvider) {
        let keyName = "api_key_\(provider.rawValue)"
        try? delete(forKey: keyName)
    }

    /// 检查指定提供商是否有 API Key
    nonisolated static func hasAPIKey(for provider: APIProvider) -> Bool {
        let keyName = "api_key_\(provider.rawValue)"
        return exists(forKey: keyName)
    }
}
