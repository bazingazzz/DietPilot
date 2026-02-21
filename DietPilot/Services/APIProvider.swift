//
//  APIProvider.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import Foundation

/// API 提供商类型
enum APIProvider: String, Codable, CaseIterable, Identifiable {
    case appleIntelligence = "apple"    // 新增：Apple Intelligence
    case claude = "claude"
    case openai = "openai"
    case gemini = "gemini"
    case ollama = "ollama"
    case custom = "custom"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .appleIntelligence: return "Apple Intelligence"
        case .claude:  return "Claude (Anthropic)"
        case .openai:  return "OpenAI (GPT-4 Vision)"
        case .gemini:  return "Gemini (Google)"
        case .ollama:  return "Ollama (本地部署)"
        case .custom:  return "自定义 API"
        }
    }

    var icon: String {
        switch self {
        case .appleIntelligence: return "apple.logo"
        case .claude:  return "sparkles"
        case .openai:  return "brain.head.profile"
        case .gemini:  return "star.fill"
        case .ollama:  return "server.rack"
        case .custom:  return "gearshape.2.fill"
        }
    }

    var defaultBaseURL: String {
        switch self {
        case .appleIntelligence: return "local"
        case .claude:  return "https://api.anthropic.com/v1"
        case .openai:  return "https://api.openai.com/v1"
        case .gemini:  return "https://generativelanguage.googleapis.com/v1"
        case .ollama:  return "http://localhost:11434/api"
        case .custom:  return ""
        }
    }

    var defaultModel: String {
        switch self {
        case .appleIntelligence: return "vision-framework"
        case .claude:  return "claude-sonnet-4-6"
        case .openai:  return "gpt-4o"
        case .gemini:  return "gemini-2.0-flash-exp"
        case .ollama:  return "llava:13b"
        case .custom:  return ""
        }
    }

    var supportedModels: [String] {
        switch self {
        case .appleIntelligence:
            return ["vision-framework"]
        case .claude:
            return [
                "claude-opus-4-6",
                "claude-sonnet-4-6",
                "claude-3-5-sonnet-20241022",
                "claude-3-opus-20240229"
            ]
        case .openai:
            return [
                "gpt-4o",
                "gpt-4o-mini",
                "gpt-4-turbo",
                "gpt-4-vision-preview"
            ]
        case .gemini:
            return [
                "gemini-2.0-flash-exp",
                "gemini-1.5-pro",
                "gemini-1.5-flash"
            ]
        case .ollama:
            return [
                "llava:13b",
                "llava:7b",
                "llava:34b",
                "bakllava",
                "moondream"
            ]
        case .custom:
            return []
        }
    }

    var requiresAPIKey: Bool {
        switch self {
        case .claude, .openai, .gemini:
            return true
        case .appleIntelligence, .ollama, .custom:
            return false  // 本地或可选
        }
    }

    var description: String {
        switch self {
        case .appleIntelligence:
            return "Apple 内置 AI，使用 Vision Framework 本地识别，完全免费，无需网络，保护隐私。"
        case .claude:
            return "Anthropic 的 Claude 模型，支持高质量的图像识别和分析。"
        case .openai:
            return "OpenAI 的 GPT-4 Vision 模型，强大的视觉理解能力。"
        case .gemini:
            return "Google 的 Gemini 多模态模型，速度快且准确。"
        case .ollama:
            return "本地部署的开源模型（如 LLaVA），无需网络连接，数据隐私性高。"
        case .custom:
            return "支持任何兼容 OpenAI API 格式的自定义服务。"
        }
    }

    var documentationURL: String {
        switch self {
        case .appleIntelligence: return "https://developer.apple.com/documentation/vision"
        case .claude:  return "https://docs.anthropic.com/en/api/vision"
        case .openai:  return "https://platform.openai.com/docs/guides/vision"
        case .gemini:  return "https://ai.google.dev/gemini-api/docs/vision"
        case .ollama:  return "https://ollama.ai/library/llava"
        case .custom:  return ""
        }
    }
}

/// API 配置
struct APIConfiguration: Codable {
    var provider: APIProvider
    var apiKey: String
    var baseURL: String
    var model: String
    var timeout: TimeInterval
    var maxRetries: Int

    init(
        provider: APIProvider,
        apiKey: String = "",
        baseURL: String? = nil,
        model: String? = nil,
        timeout: TimeInterval = 30,
        maxRetries: Int = 3
    ) {
        self.provider = provider
        self.apiKey = apiKey
        self.baseURL = baseURL ?? provider.defaultBaseURL
        self.model = model ?? provider.defaultModel
        self.timeout = timeout
        self.maxRetries = maxRetries
    }

    var isValid: Bool {
        // 检查必需的配置是否完整
        if provider.requiresAPIKey && apiKey.isEmpty {
            return false
        }
        if baseURL.isEmpty {
            return false
        }
        if model.isEmpty {
            return false
        }
        return true
    }
}
