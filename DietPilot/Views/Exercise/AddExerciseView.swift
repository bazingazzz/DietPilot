//
//  AddExerciseView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData

struct AddExerciseView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var profiles: [UserProfile]

    @State private var selectedType: ExerciseType = .running
    @State private var customName: String = ""
    @State private var durationMinutes: Int = 30
    @State private var caloriesOverride: String = ""
    @State private var useAutoCalc: Bool = true
    @State private var date: Date = Date()
    @State private var note: String = ""

    private var userWeight: Double {
        profiles.first?.weightKg ?? 65.0
    }

    private var estimatedCalories: Double {
        CalorieCalculator.estimatedCaloriesBurned(
            exerciseType: selectedType,
            durationMinutes: durationMinutes,
            weightKg: userWeight
        )
    }

    private var finalCalories: Double {
        useAutoCalc ? estimatedCalories : (Double(caloriesOverride) ?? estimatedCalories)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("运动类型") {
                    Picker("类型", selection: $selectedType) {
                        ForEach(ExerciseType.allCases, id: \.self) { type in
                            Label(type.displayName, systemImage: type.systemImageName)
                                .tag(type)
                        }
                    }
                    .pickerStyle(.navigationLink)

                    if selectedType == .other {
                        TextField("自定义运动名称", text: $customName)
                    }
                }

                Section("时长与消耗") {
                    Stepper("\(durationMinutes) 分钟", value: $durationMinutes, in: 5...300, step: 5)

                    Toggle("自动估算消耗", isOn: $useAutoCalc)

                    if useAutoCalc {
                        HStack {
                            Text("估算消耗")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(Int(estimatedCalories)) kcal")
                                .foregroundStyle(.orange)
                                .fontWeight(.medium)
                        }
                    } else {
                        HStack {
                            Text("实际消耗 (kcal)")
                            Spacer()
                            TextField("\(Int(estimatedCalories))", text: $caloriesOverride)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 80)
                        }
                    }
                }

                Section {
                    DatePicker("时间", selection: $date, displayedComponents: [.date, .hourAndMinute])
                    TextField("备注", text: $note, axis: .vertical)
                        .lineLimit(3)
                }
            }
            .navigationTitle("记录运动")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                }
            }
        }
    }

    private func save() {
        let record = ExerciseRecord()
        record.exerciseType    = selectedType.rawValue
        record.customName      = customName
        record.durationMinutes = durationMinutes
        record.caloriesBurned  = finalCalories
        record.date            = date
        record.note            = note
        modelContext.insert(record)
        dismiss()
    }
}

#Preview {
    AddExerciseView()
        .modelContainer(for: [ExerciseRecord.self, UserProfile.self], inMemory: true)
}
