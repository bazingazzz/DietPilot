//
//  CameraViewModel.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import AVFoundation
import SwiftUI
import Combine

@MainActor
class CameraViewModel: NSObject, ObservableObject {

    // MARK: - Published Properties

    @Published var isAuthorized = false
    @Published var isFlashOn = false
    @Published var capturedImage: UIImage?
    @Published var isCapturing = false
    @Published var authorizationError: String?

    // MARK: - Camera Properties

    let session = AVCaptureSession()
    private var videoDeviceInput: AVCaptureDeviceInput?
    private let photoOutput = AVCapturePhotoOutput()
    private var videoDevice: AVCaptureDevice?

    // MARK: - Initialization

    override init() {
        super.init()
    }

    // MARK: - Authorization

    func checkAuthorization() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            isAuthorized = true
            await setupCamera()
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            isAuthorized = granted
            if granted {
                await setupCamera()
            }
        case .denied, .restricted:
            isAuthorized = false
            authorizationError = "需要相机权限才能使用此功能。请在设置中开启相机权限。"
        @unknown default:
            isAuthorized = false
        }
    }

    // MARK: - Camera Setup

    func setupCamera() async {
        session.beginConfiguration()
        session.sessionPreset = .photo

        // 配置视频输入
        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            print("❌ 无法获取后置摄像头")
            session.commitConfiguration()
            return
        }

        self.videoDevice = videoDevice

        do {
            let videoDeviceInput = try AVCaptureDeviceInput(device: videoDevice)

            if session.canAddInput(videoDeviceInput) {
                session.addInput(videoDeviceInput)
                self.videoDeviceInput = videoDeviceInput
            }

            // 配置照片输出
            if session.canAddOutput(photoOutput) {
                session.addOutput(photoOutput)
                photoOutput.maxPhotoQualityPrioritization = .quality
            }

            session.commitConfiguration()

            // 启动会话（在后台线程）
            Task.detached { [weak self] in
                self?.session.startRunning()
            }

        } catch {
            print("❌ 相机配置失败: \(error)")
            session.commitConfiguration()
        }
    }

    // MARK: - Camera Actions

    func capturePhoto() {
        guard !isCapturing else { return }
        isCapturing = true

        let settings = AVCapturePhotoSettings()

        // 配置闪光灯
        if let videoDevice = videoDevice, videoDevice.hasFlash {
            settings.flashMode = isFlashOn ? .on : .off
        }

        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    func toggleFlash() {
        isFlashOn.toggle()
    }

    func resetCapture() {
        capturedImage = nil
    }

    func stopSession() {
        Task.detached { [weak self] in
            guard let self = self else { return }
            await self.session.stopRunning()
        }
    }

    func startSession() {
        Task.detached { [weak self] in
            guard let self = self else { return }
            guard await !self.session.isRunning else { return }
            await self.session.startRunning()
        }
    }

    nonisolated func getSession() -> AVCaptureSession {
        session
    }
}

// MARK: - AVCapturePhotoCaptureDelegate

extension CameraViewModel: AVCapturePhotoCaptureDelegate {

    nonisolated func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        if let error = error {
            print("❌ 拍照失败: \(error)")
            Task { @MainActor in
                self.isCapturing = false
            }
            return
        }

        guard let imageData = photo.fileDataRepresentation(),
              let image = UIImage(data: imageData) else {
            print("❌ 无法处理照片数据")
            Task { @MainActor in
                self.isCapturing = false
            }
            return
        }

        Task { @MainActor in
            self.capturedImage = image
            self.isCapturing = false
        }
    }
}
