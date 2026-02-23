//
//  AddFoodView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import SwiftData

struct AddFoodView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var defaultMealType: MealType = .breakfast

    @State private var foodName: String = ""
    @State private var calories: String = ""
    @State private var protein: String = ""
    @State private var fat: String = ""
    @State private var carbohydrate: String = ""
    @State private var selectedMealType: MealType = .breakfast
    @State private var note: String = ""

    private var canSave: Bool {
        !foodName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !(Double(calories) == nil || calories.isEmpty)
    }

    private var estimatedCalories: Double {
        (Double(protein) ?? 0) * 4 + (Double(carbohydrate) ?? 0) * 4 + (Double(fat) ?? 0) * 9
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {

                        // 食物名称
                        inputSection(title: "食物名称") {
                            TextField("例：番茄炒蛋", text: $foodName)
                                .font(.system(.body, design: .rounded))
                                .padding(14)
                                .background(Color(.secondarySystemGroupedBackground),
                                            in: RoundedRectangle(cornerRadius: 12))
                        }

                        // 餐次选择
                        inputSection(title: "餐次") {
                            HStack(spacing: 8) {
                                ForEach(MealType.allCases, id: \.self) { type in
                                    Button {
                                        selectedMealType = type
                                    } label: {
                                        VStack(spacing: 4) {
                                            Image(systemName: type.systemImageName)
                                                .font(.system(size: 16))
                                            Text(type.displayName)
                                                .font(.caption2)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .foregroundStyle(selectedMealType == type ? .white : .primary)
                                        .background(
                                            selectedMealType == type
                                                ? AnyShapeStyle(
                                                    LinearGradient(
                                                        colors: [.blue, .cyan],
                                                        startPoint: .leading,
                                                        endPoint: .trailing
                                                    )
                                                )
                                                : AnyShapeStyle(Color(.secondarySystemGroupedBackground)),
                                            in: RoundedRectangle(cornerRadius: 12)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // 营养成分
                        inputSection(title: "营养成分") {
                            VStack(spacing: 2) {
                                nutrientRow(label: "热量", unit: "kcal",
                                            color: .primary, value: $calories, isRequired: true)
                                Divider().padding(.leading, 16)
                                nutrientRow(label: "蛋白质", unit: "g",
                                            color: .blue, value: $protein)
                                Divider().padding(.leading, 16)
                                nutrientRow(label: "脂肪", unit: "g",
                                            color: .orange, value: $fat)
                                Divider().padding(.leading, 16)
                                nutrientRow(label: "碳水化合物", unit: "g",
                                            color: .green, value: $carbohydrate)

                                if estimatedCalories > 0 {
                                    Divider().padding(.leading, 16)
                                    HStack {
                                        Text("三大营养素估算热量")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        Spacer()
                                        Text("\(Int(estimatedCalories)) kcal")
                                            .font(.system(.caption, design: .rounded, weight: .medium))
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                }
                            }
                            .background(Color(.secondarySystemGroupedBackground),
                                        in: RoundedRectangle(cornerRadius: 12))
                        }

                        // 备注
                        inputSection(title: "备注（可选）") {
                            TextField("添加备注...", text: $note, axis: .vertical)
                                .font(.system(.body, design: .rounded))
                                .lineLimit(3)
                                .padding(14)
                                .background(Color(.secondarySystemGroupedBackground),
                                            in: RoundedRectangle(cornerRadius: 12))
                        }

                        // 保存按钮
                        Button {
                            save()
                        } label: {
                            Text("添加到\(selectedMealType.displayName)")
                                .font(.system(.body, design: .rounded, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .foregroundStyle(.white)
                                .background(
                                    canSave
                                        ? AnyShapeStyle(
                                            LinearGradient(
                                                colors: [.blue, .cyan],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        : AnyShapeStyle(Color.secondary),
                                    in: RoundedRectangle(cornerRadius: 16)
                                )
                        }
                        .disabled(!canSave)
                        .buttonStyle(.plain)

                        Spacer(minLength: 20)
                    }
                    .padding()
                }
            }
            .navigationTitle("手动输入")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(.secondary)
                }
            }
            .onAppear {
                selectedMealType = defaultMealType
            }
        }
    }

    // MARK: - 子组件

    @ViewBuilder
    private func inputSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)
            content()
        }
    }

    private func nutrientRow(
        label: String, unit: String, color: Color,
        value: Binding<String>, isRequired: Bool = false
    ) -> some View {
        HStack {
            HStack(spacing: 4) {
                Circle()
                    .fill(isRequired ? color : color.opacity(0.6))
                    .frame(width: 6, height: 6)
                Text(label)
                    .font(.system(.subheadline, design: .rounded))
            }
            Spacer()
            TextField("0", text: value)
                .font(.system(.body, design: .rounded, weight: .medium))
                .foregroundStyle(color)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
            Text(unit)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 32, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - 保存

    private func save() {
        let entry = FoodEntry()
        entry.foodName     = foodName.trimmingCharacters(in: .whitespaces)
        entry.calories     = Double(calories) ?? 0
        entry.protein      = Double(protein) ?? 0
        entry.fat          = Double(fat) ?? 0
        entry.carbohydrate = Double(carbohydrate) ?? 0
        entry.mealType     = selectedMealType.rawValue
        entry.date         = Date()
        entry.note         = note
        modelContext.insert(entry)
        dismiss()
    }
}

#Preview {
    AddFoodView()
        .modelContainer(for: FoodEntry.self, inMemory: true)
}
