//
//  CameraPickerView.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import SwiftUI
import UIKit

// MARK: - 图片来源选择 Sheet

struct ImageSourceActionSheet: View {
    @Binding var isPresented: Bool
    @Binding var showCamera: Bool
    @Binding var showPhotoLibrary: Bool

    var body: some View {
        // 使用 confirmationDialog 由调用方处理，此视图仅作占位
        EmptyView()
    }
}

// MARK: - 相机/相册选择器（UIImagePickerController 包装）

struct CameraPickerView: UIViewControllerRepresentable {
    let sourceType: UIImagePickerController.SourceType
    let onImagePicked: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        picker.allowsEditing = false
        if sourceType == .camera {
            picker.cameraCaptureMode = .photo
        }
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPickerView

        init(_ parent: CameraPickerView) {
            self.parent = parent
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImagePicked(image)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - 便捷相机按钮视图修饰器

/// 统一管理拍照/相册选择逻辑的 ViewModel 风格 State 容器
@Observable
final class ImagePickerState {
    var showActionSheet = false
    var showCamera = false
    var showPhotoLibrary = false
    var pickedImage: UIImage? = nil

    var isCameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func handleCameraTap() {
        if isCameraAvailable {
            showActionSheet = true
        } else {
            // 模拟器或无相机设备直接打开相册
            showPhotoLibrary = true
        }
    }
}
