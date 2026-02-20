//
//  AddWeightView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData

struct AddWeightView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var profiles: [UserProfile]

    @State private var weightStr: String = ""
    @State private var bodyFatStr: String = ""
    @State private var date: Date = Date()
    @State private var note: String = ""

    private var heightCm: Double {
        profiles.first?.heightCm ?? 170
    }

    private var bmi: Double? {
        guard let w = Double(weightStr), w > 0 else { return nil }
        return CalorieCalculator.bmi(weightKg: w, heightCm: heightCm)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("体重数据") {
                    HStack {
                        Text("体重 (kg)")
                        Spacer()
                        TextField("0.0", text: $weightStr)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }
                    HStack {
                        Text("体脂率 (%) 可选")
                        Spacer()
                        TextField("—", text: $bodyFatStr)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }

                    if let bmiValue = bmi {
                        HStack {
                            Text("BMI")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(String(format: "%.1f", bmiValue))
                                .fontWeight(.medium)
                            Text(CalorieCalculator.bmiCategory(bmi: bmiValue))
                                .font(.caption)
                                .foregroundStyle(bmiColor(bmiValue))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(bmiColor(bmiValue).opacity(0.15), in: Capsule())
                        }
                    }
                }

                Section {
                    DatePicker("记录时间", selection: $date, displayedComponents: [.date])
                    TextField("备注", text: $note, axis: .vertical)
                        .lineLimit(3)
                }
            }
            .navigationTitle("记录体重")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(Double(weightStr) == nil)
                }
            }
        }
    }

    private func bmiColor(_ bmi: Double) -> Color {
        switch bmi {
        case ..<18.5: return .blue
        case 18.5..<24.0: return .green
        case 24.0..<28.0: return .orange
        default: return .red
        }
    }

    private func save() {
        guard let weight = Double(weightStr) else { return }
        let record = WeightRecord()
        record.weightKg           = weight
        record.bodyFatPercentage  = Double(bodyFatStr)
        record.date               = date
        record.note               = note
        modelContext.insert(record)
        dismiss()
    }
}

#Preview {
    AddWeightView()
        .modelContainer(for: [WeightRecord.self, UserProfile.self], inMemory: true)
}
