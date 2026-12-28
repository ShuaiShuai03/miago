import ImageIO
import Observation
import SwiftUI
import UIKit

nonisolated struct PetSwatch: Equatable, Sendable {
    var hue: Double
    var saturation: Double

    private static let sampleSide = 48
    private static let foliage = 48.0..<170.0

    init(hue: Double, saturation: Double) {
        self.hue = Self.avoidingReservedHues(hue)
        self.saturation = saturation
    }

    init?(photo: Data?) {
        guard let photo, let source = CGImageSourceCreateWithData(photo as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Self.sampleSide,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let side = Self.sampleSide
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: side,
                height: side,
                bitsPerComponent: 8,
                bytesPerRow: side * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return nil }
        self.init(pixels: pixels, side: side)
    }

    init?(pixels: [UInt8], side: Int) {
        let binCount = 36
        var weights = [Double](repeating: 0, count: binCount)
        var hues = [Double](repeating: 0, count: binCount)
        var saturations = [Double](repeating: 0, count: binCount)
        var total = 0.0
        let middle = Double(side - 1) / 2
        for y in 0..<side {
            for x in 0..<side {
                let offset = (y * side + x) * 4
                let red = Double(pixels[offset]) / 255
                let green = Double(pixels[offset + 1]) / 255
                let blue = Double(pixels[offset + 2]) / 255
                let distance = hypot(Double(x) - middle, Double(y) - middle) / max(1, middle)
                let focus = exp(-distance * distance * 3)
                total += focus
                let high = max(red, green, blue)
                let delta = high - min(red, green, blue)
                guard high > 0.2, delta / high > 0.2 else { continue }
                var hue: Double
                if high == red {
                    hue = (green - blue) / delta
                } else if high == green {
                    hue = (blue - red) / delta + 2
                } else {
                    hue = (red - green) / delta + 4
                }
                hue = (hue / 6).truncatingRemainder(dividingBy: 1)
                if hue < 0 { hue += 1 }
                let weight = focus * delta * (Self.foliage.contains(hue * 360) ? 0.12 : 1)
                let bin = min(binCount - 1, Int(hue * Double(binCount)))
                weights[bin] += weight
                hues[bin] += hue * weight
                saturations[bin] += delta / high * weight
            }
        }
        guard total > 0, weights.reduce(0, +) / total > 0.05 else { return nil }
        let smoothed = (0..<binCount).map { weights[($0 + binCount - 1) % binCount] + weights[$0] * 2 + weights[($0 + 1) % binCount] }
        guard let best = smoothed.indices.max(by: { smoothed[$0] < smoothed[$1] }), weights[best] > 0 else { return nil }
        self.init(hue: hues[best] / weights[best], saturation: saturations[best] / weights[best])
    }

    private static func avoidingReservedHues(_ hue: Double) -> Double {
        let degrees = hue * 360
        if degrees >= 325 || degrees < 14 { return 18.0 / 360 }
        if degrees >= 30 && degrees < 44 { return 24.0 / 360 }
        if degrees >= 44 && degrees < 54 { return 60.0 / 360 }
        if degrees >= 160 && degrees < 182 { return 148.0 / 360 }
        if degrees >= 182 && degrees < 205 { return 214.0 / 360 }
        return hue
    }

    static let lightContrast = 5.6
    static let darkContrast = 6.5
    static let darkCard = (red: 0.145, green: 0.125, blue: 0.106)

    static func luminance(red: Double, green: Double, blue: Double) -> Double {
        func linear(_ value: Double) -> Double {
            value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    static func contrast(_ first: Double, _ second: Double) -> Double {
        (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }

    static func rgb(hue: Double, saturation: Double, brightness: Double) -> (red: Double, green: Double, blue: Double) {
        let sector = (hue * 6).truncatingRemainder(dividingBy: 6)
        let chroma = brightness * saturation
        let second = chroma * (1 - abs(sector.truncatingRemainder(dividingBy: 2) - 1))
        let base = brightness - chroma
        let parts: (Double, Double, Double) = switch Int(sector) {
        case 0: (chroma, second, 0)
        case 1: (second, chroma, 0)
        case 2: (0, chroma, second)
        case 3: (0, second, chroma)
        case 4: (second, 0, chroma)
        default: (chroma, 0, second)
        }
        return (parts.0 + base, parts.1 + base, parts.2 + base)
    }

    var lightAccent: (red: Double, green: Double, blue: Double) {
        let strength = min(0.86, max(0.62, saturation))
        var brightness = 0.82
        var color = Self.rgb(hue: hue, saturation: strength, brightness: brightness)
        while Self.contrast(1, Self.luminance(red: color.red, green: color.green, blue: color.blue)) < Self.lightContrast, brightness > 0.2 {
            brightness -= 0.01
            color = Self.rgb(hue: hue, saturation: strength, brightness: brightness)
        }
        return color
    }

    var darkAccent: (red: Double, green: Double, blue: Double) {
        let card = Self.luminance(red: Self.darkCard.red, green: Self.darkCard.green, blue: Self.darkCard.blue)
        var strength = min(0.55, max(0.4, saturation))
        var color = Self.rgb(hue: hue, saturation: strength, brightness: 0.96)
        while Self.contrast(card, Self.luminance(red: color.red, green: color.green, blue: color.blue)) < Self.darkContrast, strength > 0.1 {
            strength -= 0.02
            color = Self.rgb(hue: hue, saturation: strength, brightness: 0.98)
        }
        return color
    }

    var accent: Color {
        dynamic(light: lightAccent, dark: darkAccent)
    }

    var subtle: Color {
        dynamic(light: Self.rgb(hue: hue, saturation: 0.11, brightness: 0.99), dark: Self.rgb(hue: hue, saturation: 0.55, brightness: 0.24))
    }

    var glow: Color {
        dynamic(light: Self.rgb(hue: hue, saturation: 0.5, brightness: 0.97), dark: Self.rgb(hue: hue, saturation: 0.72, brightness: 0.46))
    }

    private func dynamic(light: (red: Double, green: Double, blue: Double), dark: (red: Double, green: Double, blue: Double)) -> Color {
        let lightColor = UIColor(red: light.red, green: light.green, blue: light.blue, alpha: 1)
        let darkColor = UIColor(red: dark.red, green: dark.green, blue: dark.blue, alpha: 1)
        return Color(uiColor: UIColor { @Sendable traits in
            traits.userInterfaceStyle == .dark ? darkColor : lightColor
        })
    }
}

@Observable
final class PetTheme {
    static let shared = PetTheme()

    private(set) var swatch: PetSwatch?

    func use(photo: Data?) {
        let next = PetSwatch(photo: photo)
        if next != swatch { swatch = next }
    }

    var accent: Color { swatch?.accent ?? Color("Accent") }
    var accentSubtle: Color { swatch?.subtle ?? Color("AccentSubtle") }
    var glow: Color { swatch?.glow ?? Color("Accent") }
}
