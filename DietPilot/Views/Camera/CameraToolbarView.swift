//
//  CameraToolbarView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI

/// 相机底部工具栏
struct CameraToolbarView: View {
    let isFlashOn: Bool
    @Binding var scanMode: ScanMode
    let onCapture: () -> Void
    let onFlashToggle: () -> Void
    let onGalleryTap: () -> Void

    var body: some View {
        VStack {
            Spacer()

            VStack(spacing: 16) {
                // 扫描模式切换
                modePicker

                // 工具栏主体
                HStack(spacing: 0) {
                    // 左侧：闪光灯
                    Button(action: onFlashToggle) {
                        ZStack {
                            Circle()
                                .fill(.ultraThinMaterial)
                                .frame(width: 48, height: 48)

                            Image(systemName: isFlashOn ? "bolt.fill" : "bolt.slash.fill")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(isFlashOn ? .yellow : .white.opacity(0.8))
                        }
                    }
                    .padding(.leading, 36)

                    Spacer()

                    // 中间：快门按钮
                    ShutterButton(action: onCapture)

                    Spacer()

                    // 右侧：相册
                    Button(action: onGalleryTap) {
                        ZStack {
                            Circle()
                                .fill(.ultraThinMaterial)
                                .frame(width: 48, height: 48)

                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(.white.opacity(0.8))
                        }
                    }
                    .padding(.trailing, 36)
                }
                .padding(.bottom, 36)
            }
        }
        .background(
            LinearGradient(
                colors: [
                    Color.black.opacity(0),
                    Color.black.opacity(0.15),
                    Color.black.opacity(0.4)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        )
    }

    // MARK: - 模式切换器

    private var modePicker: some View {
        HStack(spacing: 6) {
            ForEach(ScanMode.allCases, id: \.self) { mode in
                Button {
                    withAnimation(.spring(duration: 0.3)) {
                        scanMode = mode
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: mode.icon)
                            .font(.system(size: 11, weight: .semibold))
                        Text(mode.displayName)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(scanMode == mode ? .white : .white.opacity(0.55))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        scanMode == mode
                            ? AnyShapeStyle(
                                LinearGradient(
                                    colors: [Color.blue.opacity(0.7), Color.cyan.opacity(0.7)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            : AnyShapeStyle(Color.white.opacity(0.08)),
                        in: Capsule()
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// 快门按钮组件
struct ShutterButton: View {
    let action: () -> Void
    @State private var isPressed = false
    @State private var ringRotation: Double = 0

    private let gradient = AngularGradient(
        colors: [.blue, .cyan, .blue.opacity(0.6), .cyan, .blue],
        center: .center
    )

    var body: some View {
        Button(action: {
            let impact = UIImpactFeedbackGenerator(style: .medium)
            impact.impactOccurred()

            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                isPressed = true
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    isPressed = false
                }
            }

            action()
        }) {
            ZStack {
                // 外圈发光
                Circle()
                    .stroke(Color.cyan.opacity(0.25), lineWidth: 5)
                    .frame(width: 80, height: 80)
                    .blur(radius: 3)

                // 外圈渐变旋转环
                Circle()
                    .stroke(gradient, lineWidth: 3)
                    .frame(width: 78, height: 78)
                    .rotationEffect(.degrees(ringRotation))

                // 内圈
                Circle()
                    .fill(Color.white)
                    .frame(width: 64, height: 64)
                    .scaleEffect(isPressed ? 0.85 : 1.0)
            }
        }
        .buttonStyle(.plain)
        .onAppear {
            withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) {
                ringRotation = 360
            }
        }
    }
}

#Preview {
    ZStack {
        Color.black
        CameraToolbarView(
            isFlashOn: false,
            scanMode: .constant(.food),
            onCapture: {},
            onFlashToggle: {},
            onGalleryTap: {}
        )
    }
    .ignoresSafeArea()
}
