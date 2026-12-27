import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum CropGeometry {
    static let marginFraction = 0.10
    static let minimumCropSide = 100
    static let storedCropSide = 360
    static let detectionMaximumPixelSize = 1600

    static func squareCrop(box: CGRect, imageWidth: Int, imageHeight: Int) -> CGRect {
        let width = Double(imageWidth)
        let height = Double(imageHeight)
        let wanted = max(Double(box.width), Double(box.height)) * (1 + 2 * marginFraction)
        let side = max(1, min(wanted, min(width, height)).rounded(.down))
        let left = min(max((Double(box.midX) - side / 2).rounded(), 0), width - side)
        let top = min(max((Double(box.midY) - side / 2).rounded(), 0), height - side)
        return CGRect(x: left, y: top, width: side, height: side)
    }
}

enum QualityMeasure {
    static let analysisSide = 256

    static func meanLuminance(_ pixels: [UInt8]) -> Double {
        guard !pixels.isEmpty else { return 0 }
        var total = 0
        for value in pixels {
            total += Int(value)
        }
        return Double(total) / Double(pixels.count) / 255
    }

    static func laplacianVariance(_ pixels: [UInt8], side: Int) -> Double {
        guard side > 2, pixels.count == side * side else { return 0 }
        var sum = 0.0
        var sumOfSquares = 0.0
        var count = 0.0
        for row in 1..<(side - 1) {
            for column in 1..<(side - 1) {
                let index = row * side + column
                let centre = Double(pixels[index])
                let neighbours = Double(pixels[index - 1]) + Double(pixels[index + 1])
                    + Double(pixels[index - side]) + Double(pixels[index + side])
                let response = neighbours - 4 * centre
                sum += response
                sumOfSquares += response * response
                count += 1
            }
        }
        let mean = sum / count
        return sumOfSquares / count - mean * mean
    }
}

enum ImageSupport {
    static func loadUprightImage(at url: URL, maximumPixelSize: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maximumPixelSize,
            kCGImageSourceShouldCacheImmediately: true,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    static func render(_ image: CGImage, width: Int, height: Int, gray: Bool) -> CGContext? {
        let colorSpace = gray ? CGColorSpaceCreateDeviceGray() : CGColorSpace(name: CGColorSpace.sRGB)!
        let bitmapInfo = gray ? CGImageAlphaInfo.none.rawValue : CGImageAlphaInfo.noneSkipLast.rawValue
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: colorSpace, bitmapInfo: bitmapInfo
        ) else { return nil }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return context
    }

    static func grayscalePixels(of image: CGImage, width: Int, height: Int) -> [UInt8]? {
        guard let context = render(image, width: width, height: height, gray: true),
              let data = context.data else { return nil }
        let rowBytes = context.bytesPerRow
        let buffer = data.bindMemory(to: UInt8.self, capacity: rowBytes * height)
        var pixels = [UInt8](repeating: 0, count: width * height)
        for row in 0..<height {
            for column in 0..<width {
                pixels[row * width + column] = buffer[row * rowBytes + column]
            }
        }
        return pixels
    }

    static func crop(_ image: CGImage, to rect: CGRect, side: Int) -> CGImage? {
        guard let cropped = image.cropping(to: rect) else { return nil }
        return render(cropped, width: side, height: side, gray: false)?.makeImage()
    }

    static func writeJPEG(_ image: CGImage, to url: URL, quality: Double) -> Bool {
        guard let destination = CGImageDestinationCreateWithURL(
            url as CFURL, UTType.jpeg.identifier as CFString, 1, nil
        ) else { return false }
        let options: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: quality]
        CGImageDestinationAddImage(destination, image, options as CFDictionary)
        return CGImageDestinationFinalize(destination)
    }

    static func differenceHash(of image: CGImage) -> UInt64? {
        guard let pixels = grayscalePixels(of: image, width: 9, height: 8) else { return nil }
        var hash: UInt64 = 0
        for row in 0..<8 {
            for column in 0..<8 {
                hash <<= 1
                if pixels[row * 9 + column] > pixels[row * 9 + column + 1] {
                    hash |= 1
                }
            }
        }
        return hash
    }

    static func qualityPixels(of image: CGImage) -> [UInt8]? {
        grayscalePixels(of: image, width: QualityMeasure.analysisSide, height: QualityMeasure.analysisSide)
    }
}
