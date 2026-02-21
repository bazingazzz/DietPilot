//
//  ScanningOverlayView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI

// MARK: - 扫描模式

enum ScanMode: String, CaseIterable {
    case food     = "food"
    case barcode  = "barcode"
    case label    = "label"

    var displayName: String {
        switch self {
        case .food:    return "食物识别"
        case .barcode: return "条码扫描"
        case .label:   return "食品标签"
        }
    }

    var icon: String {
        switch self {
        case .food:    return "fork.knife"
        case .barcode: return "barcode.viewfinder"
        case .label:   return "doc.text.viewfinder"
        }
    }

    var hint: String {
        switch self {
        case .food:    return "将食物置于画面中"
        case .barcode: return "对准食品条码"
        case .label:   return "对准食品营养标签"
        }
    }
}

// MARK: - 扫描引导覆盖层

struct ScanningOverlayView: View {
    let mode: ScanMode
    @State private var scanLineOffset: CGFloat = -1
    @State private var pulseScale: CGFloat = 1.0

    private var frameWidth: CGFloat {
        mode == .barcode ? 280 : 300
    }
    private var frameHeight: CGFloat {
        mode == .barcode ? 160 : 300
    }
    private var cornerRadius: CGFloat {
        mode == .barcode ? 16 : 24
    }

    var body: some View {
        ZStack {
            // 柔和暗角（极淡）
            Color.black.opacity(0.2)
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .frame(width: frameWidth, height: frameHeight)
                        .blendMode(.destinationOut)
                )
                .compositingGroup()

            // 对焦框 — 柔和圆角矩形（白色半透明描边）
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(Color.white.opacity(0.35), lineWidth: 1)
                .frame(width: frameWidth, height: frameHeight)
                .scaleEffect(pulseScale)

            // 扫描线
            scanLine

            // 底部提示
            VStack {
                Spacer()
                    .frame(height: frameHeight / 2 + 40)

                Text(mode.hint)
                    .font(.system(.subheadline, design: .rounded, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 9)
                    .background(
                        Capsule()
                            .fill(.ultraThinMaterial)
                    )

                Spacer()
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
                pulseScale = 1.015
            }
        }
        .allowsHitTesting(false)
        .animation(.easeInOut(duration: 0.35), value: mode)
    }

    // MARK: - 扫描线

    private var scanLine: some View {
        GeometryReader { _ in
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.cyan.opacity(0),
                            Color.cyan.opacity(0.35),
                            Color.white.opacity(0.6),
                            Color.cyan.opacity(0.35),
                            Color.cyan.opacity(0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: frameWidth - 40, height: 1.5)
                .blur(radius: 0.5)
                .offset(y: scanLineOffset * (frameHeight / 2 - 16))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            withAnimation(
                .easeInOut(duration: 2.0)
                .repeatForever(autoreverses: true)
            ) {
                scanLineOffset = 1
            }
        }
    }
}

#Preview {
    ZStack {
        Color.gray
        ScanningOverlayView(mode: .food)
    }
    .ignoresSafeArea()
}
