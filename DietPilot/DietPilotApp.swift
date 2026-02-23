//
//  DietPilotApp.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData

@main
struct DietPilotApp: App {

    init() {
        // 应用启动时执行 Keychain 迁移
        KeychainMigration.migrateIfNeeded()
    }

    @MainActor
    private static func setupDefaultAPIProvider() {
        let manager = APIConfigurationManager.shared

        // 如果还没有任何配置，设置 Apple Intelligence 为默认
        if manager.configurations.isEmpty {
            let appleConfig = APIConfiguration(
                provider: .appleIntelligence,
                apiKey: "",  // 不需要
                baseURL: "local",
                model: "vision-framework"
            )
            manager.saveConfiguration(appleConfig)
            manager.setCurrentProvider(.appleIntelligence)

            print("✅ 已自动配置 Apple Intelligence 作为默认 AI 提供商")
        }
    }

    // MARK: - SwiftData Container

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            // 现有模型
            UserProfile.self,
            FoodEntry.self,
            WeightRecord.self,
            ExerciseRecord.self,
            DailyGoal.self,
            // Agent 模型
            AgentInsight.self,
            ConversationMessage.self,
            ContextSnapshot.self,
            // Phase 4 新增模型
            InsightExecution.self,
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            RootView(modelContext: sharedModelContainer.mainContext)
                .task {
                    // 配置默认 API 提供商（如果没有配置）
                    Self.setupDefaultAPIProvider()
                }
        }
        .modelContainer(sharedModelContainer)
    }
}

// MARK: - Root View with Agent Coordinator

@MainActor
struct RootView: View {
    let modelContext: ModelContext

    @StateObject private var agentCoordinator: AgentCoordinator

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        _agentCoordinator = StateObject(wrappedValue: AgentCoordinator(modelContext: modelContext))
    }

    var body: some View {
        MainTabView()
            .environmentObject(agentCoordinator)
    }
}
