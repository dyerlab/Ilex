//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  RasterImage.swift
//  Ilex
//
//  Plain pixel buffers for the card pipeline. The pipeline is ordinary loops over
//  arrays rather than Core Image filters so every step can be unit-tested with
//  synthetic cards and ported unchanged to a desktop or server re-run later.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// An 8-bit RGBA image in sRGB, rows top to bottom, alpha last and ignored.
nonisolated struct RGBAImage: Sendable {
    /// Width in pixels.
    let width: Int
    /// Height in pixels.
    let height: Int
    /// `width * height * 4` bytes: red, green, blue, alpha.
    var pixels: [UInt8]

    /// Wraps existing pixels.
    ///
    /// - Parameters:
    ///   - width: Width in pixels.
    ///   - height: Height in pixels.
    ///   - pixels: `width * height * 4` RGBA bytes.
    init(width: Int, height: Int, pixels: [UInt8]) {
        precondition(pixels.count == width * height * 4, "RGBA buffer size doesn't match its dimensions")
        self.width = width
        self.height = height
        self.pixels = pixels
    }

    /// A blank image filled with one colour.
    ///
    /// - Parameters:
    ///   - width: Width in pixels.
    ///   - height: Height in pixels.
    ///   - gray: Value for red, green and blue.
    init(width: Int, height: Int, gray: UInt8) {
        var pixels = [UInt8](repeating: gray, count: width * height * 4)
        for index in stride(from: 3, to: pixels.count, by: 4) {
            pixels[index] = 255
        }
        self.init(width: width, height: height, pixels: pixels)
    }

    /// Draws a Core Graphics image into a new buffer.
    ///
    /// - Parameter image: The image.
    /// - Returns: The pixels, or `nil` if drawing fails.
    init?(cgImage image: CGImage) {
        let width = image.width
        let height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress,
                                          width: width,
                                          height: height,
                                          bitsPerComponent: 8,
                                          bytesPerRow: width * 4,
                                          space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        self.init(width: width, height: height, pixels: pixels)
    }

    /// Decodes encoded image data, upright and no larger than a size.
    ///
    /// - Parameters:
    ///   - data: JPEG, HEIC, PNG or any format ImageIO reads.
    ///   - maxPixelSize: Longest edge of the decoded image.
    /// - Returns: The pixels, or `nil` if the data isn't a readable image.
    static func decode(_ data: Data, maxPixelSize: Int) -> RGBAImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return RGBAImage(cgImage: image)
    }

    /// The image as a Core Graphics image.
    var cgImage: CGImage? {
        let data = Data(pixels) as CFData
        guard let provider = CGDataProvider(data: data) else { return nil }
        return CGImage(width: width,
                       height: height,
                       bitsPerComponent: 8,
                       bitsPerPixel: 32,
                       bytesPerRow: width * 4,
                       space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                       provider: provider,
                       decode: nil,
                       shouldInterpolate: true,
                       intent: .defaultIntent)
    }

    /// Encodes the image as JPEG.
    ///
    /// - Parameter quality: JPEG quality, 0–1.
    /// - Returns: JPEG bytes, or `nil` if encoding fails.
    func jpegData(quality: Double) -> Data? {
        guard let image = cgImage else { return nil }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil)
        else { return nil }
        let options: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: quality]
        CGImageDestinationAddImage(destination, image, options as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return output as Data
    }

    /// Brightness of every pixel, `(r + 2g + b) / 4`.
    var luminance: GrayImage {
        var values = [UInt8](repeating: 0, count: width * height)
        pixels.withUnsafeBufferPointer { source in
            for index in 0..<(width * height) {
                let base = index * 4
                let sum = Int(source[base]) + 2 * Int(source[base + 1]) + Int(source[base + 2])
                values[index] = UInt8(sum / 4)
            }
        }
        return GrayImage(width: width, height: height, pixels: values)
    }

    /// A rectangle of the image; the rectangle must lie inside it.
    ///
    /// - Parameters:
    ///   - x: Left edge.
    ///   - y: Top edge.
    ///   - cropWidth: Width.
    ///   - cropHeight: Height.
    /// - Returns: The cropped image.
    func cropped(x: Int, y: Int, width cropWidth: Int, height cropHeight: Int) -> RGBAImage {
        var output = [UInt8](repeating: 0, count: cropWidth * cropHeight * 4)
        for row in 0..<cropHeight {
            let sourceStart = ((y + row) * width + x) * 4
            let targetStart = row * cropWidth * 4
            output[targetStart..<(targetStart + cropWidth * 4)] = pixels[sourceStart..<(sourceStart + cropWidth * 4)]
        }
        return RGBAImage(width: cropWidth, height: cropHeight, pixels: output)
    }

    /// Bilinear sample at a point; white outside the image.
    ///
    /// - Parameters:
    ///   - x: Horizontal position in pixels (pixel centres at `n + 0.5`).
    ///   - y: Vertical position in pixels.
    ///   - output: Receives red, green and blue.
    func sample(x: Double, y: Double, into output: inout (UInt8, UInt8, UInt8)) {
        let px = x - 0.5
        let py = y - 0.5
        let x0 = Int(px.rounded(.down))
        let y0 = Int(py.rounded(.down))
        guard x0 >= 0, y0 >= 0, x0 + 1 < width, y0 + 1 < height else {
            output = (255, 255, 255)
            return
        }
        let fx = px - Double(x0)
        let fy = py - Double(y0)
        let i00 = (y0 * width + x0) * 4
        let i10 = i00 + 4
        let i01 = i00 + width * 4
        let i11 = i01 + 4
        func blend(_ channel: Int) -> UInt8 {
            let top = Double(pixels[i00 + channel]) * (1 - fx) + Double(pixels[i10 + channel]) * fx
            let bottom = Double(pixels[i01 + channel]) * (1 - fx) + Double(pixels[i11 + channel]) * fx
            return UInt8((top * (1 - fy) + bottom * fy).rounded())
        }
        output = (blend(0), blend(1), blend(2))
    }
}

/// An 8-bit single-channel image, rows top to bottom.
nonisolated struct GrayImage: Sendable {
    /// Width in pixels.
    let width: Int
    /// Height in pixels.
    let height: Int
    /// `width * height` values.
    var pixels: [UInt8]

    /// A copy shrunk by a whole factor, each output pixel the mean of a `factor × factor` block.
    ///
    /// - Parameter factor: Shrink factor, 1 or more.
    /// - Returns: The smaller image.
    func downscaled(by factor: Int) -> GrayImage {
        guard factor > 1 else { return self }
        let outWidth = width / factor
        let outHeight = height / factor
        var output = [UInt8](repeating: 0, count: outWidth * outHeight)
        let area = factor * factor
        for row in 0..<outHeight {
            for column in 0..<outWidth {
                var sum = 0
                for dy in 0..<factor {
                    let base = (row * factor + dy) * width + column * factor
                    for dx in 0..<factor {
                        sum += Int(pixels[base + dx])
                    }
                }
                output[row * outWidth + column] = UInt8(sum / area)
            }
        }
        return GrayImage(width: outWidth, height: outHeight, pixels: output)
    }

    /// Mean value in a small square around a point, clamped to the image.
    ///
    /// - Parameters:
    ///   - x: Centre column.
    ///   - y: Centre row.
    ///   - radius: Half-width of the square.
    /// - Returns: The mean, 0–255.
    func mean(aroundX x: Double, y: Double, radius: Int) -> Double {
        let cx = Int(x)
        let cy = Int(y)
        var sum = 0
        var count = 0
        for row in max(0, cy - radius)...min(height - 1, max(0, cy + radius)) {
            for column in max(0, cx - radius)...min(width - 1, max(0, cx + radius)) {
                sum += Int(pixels[row * width + column])
                count += 1
            }
        }
        return count == 0 ? 0 : Double(sum) / Double(count)
    }
}
