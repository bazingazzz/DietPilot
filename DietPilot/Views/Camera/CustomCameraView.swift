//
//  CustomCameraView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI

/// 自定义相机主视图
struct CustomCameraView: View {
    @StateObject private var viewModel = CameraViewModel()
    @Environment(\.dismiss) private var dismiss

    let onImageCaptured: (UIImage) -> Void
    var defaultMealType: MealType = .breakfast

    @State private var showPhotoLibrary = false
    @State private var showAuthorizationAlert = false
    @State private var scanMode: ScanMode = .food
    @State private var capturedForRecognition: UIImage? = nil
    @State private var showRecognition = false
    @State private var didSaveRecognition = false

    var body: some View {
        ZStack {
            if viewModel.isAuthorized {
                // 相机预览
                cameraPreview

                // 扫描引导框
                ScanningOverlayView(mode: scanMode)

                // 底部工具栏（先渲染，层级较低）
                CameraToolbarView(
                    isFlashOn: viewModel.isFlashOn,
                    scanMode: $scanMode,
                    onCapture: { viewModel.capturePhoto() },
                    onFlashToggle: { viewModel.toggleFlash() },
                    onGalleryTap: { showPhotoLibrary = true }
                )

                // 顶部导航栏（后渲染，层级更高，确保 X 按钮可点击）
                topNavigationBar

                // 拍照中的加载提示
                if viewModel.isCapturing {
                    capturingOverlay
                }

            } else {
                // 权限请求界面
                authorizationView
            }
        }
        .ignoresSafeArea()
        .task {
            await viewModel.checkAuthorization()
        }
        .onChange(of: viewModel.capturedImage) { _, newImage in
            if let image = newImage {
                capturedForRecognition = image
                showRecognition = true
            }
        }
        .onDisappear {
            viewModel.stopSession()
        }
        .sheet(isPresented: $showPhotoLibrary) {
            CameraPickerView(sourceType: .photoLibrary) { image in
                capturedForRecognition = image
                showRecognition = true
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showRecognition, onDismiss: {
            if didSaveRecognition, let img = capturedForRecognition {
                onImageCaptured(img)
                dismiss()
            } else {
                // 用户取消或重新拍照，重置状态
                capturedForRecognition = nil
                viewModel.resetCapture()
            }
        }) {
            if let img = capturedForRecognition {
                FoodRecognitionView(image: img, defaultMealType: defaultMealType, onSaved: {
                    didSaveRecognition = true
                })
            }
        }
        .alert("需要相机权限", isPresented: $showAuthorizationAlert) {
            Button("前往设置") {
                if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(settingsURL)
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text(viewModel.authorizationError ?? "请在设置中开启相机权限")
        }
    }

    // MARK: - 相机预览

    private var cameraPreview: some View {
        CameraPreviewLayer(session: viewModel.getSession())
            .ignoresSafeArea()
    }

    // MARK: - 顶部导航栏

    private var topNavigationBar: some View {
        VStack {
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 38, height: 38)
                        .background(
                            Circle()
                                .fill(.ultraThinMaterial)
                                .shadow(color: .black.opacity(0.2), radius: 8, y: 2)
                        )
                }
                .padding(.leading, 20)

                Spacer()

                // AI Scanner 标题（带图标和渐变下划线）
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                    Text("AI 识别")
                        .font(.system(.headline, design: .rounded, weight: .semibold))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .shadow(color: .cyan.opacity(0.2), radius: 8, y: 2)
                )

                Spacer()

                // 占位，保持标题居中
                Color.clear
                    .frame(width: 38, height: 38)
                    .padding(.trailing, 20)
            }
            .padding(.top, 60)

            Spacer()
        }
    }

    // MARK: - 拍照中提示

    private var capturingOverlay: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.5)

                Text("拍摄中...")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundColor(.white)
            }
            .padding(32)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(.ultraThinMaterial)
            )
        }
    }

    // MARK: - 权限请求界面

    private var authorizationView: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 32) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 72, weight: .ultraLight))
                    .foregroundColor(.white.opacity(0.8))

                VStack(spacing: 12) {
                    Text("需要相机权限")
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .foregroundColor(.white)

                    Text("请允许访问相机以识别食物\n并记录营养信息")
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                }

                Button {
                    showAuthorizationAlert = true
                } label: {
                    Text("前往设置")
                        .font(.system(.body, design: .rounded, weight: .semibold))
                        .foregroundColor(.black)
                        .frame(maxWidth: 200)
                        .padding(.vertical, 16)
                        .background(
                            Capsule()
                                .fill(.white)
                        )
                }

                Button("取消") {
                    dismiss()
                }
                .font(.system(.subheadline, design: .rounded))
                .foregroundColor(.white.opacity(0.7))
            }
            .padding()
        }
    }
}

#Preview {
    CustomCameraView { _ in }
}
