//
//  ImageCompressor.swift
//  DietPilot
//
//  Created by bruce on 2/20/26.
//

import UIKit

enum ImageCompressor {
    static func compressThumbnail(_ image: UIImage, maxDimension: CGFloat = 300) -> Data? {
        let size = image.size
        let scale: CGFloat
        if size.width > size.height {
            scale = maxDimension / size.width
        } else {
            scale = maxDimension / size.height
        }

        guard scale < 1.0 else {
            return image.jpegData(compressionQuality: 0.7)
        }

        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
        return resized.jpegData(compressionQuality: 0.7)
    }
}
