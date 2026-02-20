//
//  MainTabView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData

struct MainTabView: View {
    var body: some View {
        DietRecordView()
    }
}

#Preview {
    MainTabView()
        .modelContainer(for: [UserProfile.self, FoodEntry.self, WeightRecord.self, ExerciseRecord.self, DailyGoal.self], inMemory: true)
}
