//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PhotoProcessor.swift
//  Ilex
//
//  Uses ImageIO's thumbnail path rather than drawing a UIImage: it decodes at the
//  target size (far less memory for a 48 MP photo), applies the EXIF rotation, and
//  writes a JPEG without the original's metadata. Works on Data so it can run off
//  the main actor.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Turns camera or library images into the downscaled JPEGs stored on a tree.
nonisolated enum PhotoProcessor {
    /// Longest edge of a stored photo, in pixels; keeps exports small while staying sharp on a laptop screen.
    static let maximumPixelSize = 2048
    /// JPEG quality of a stored photo (0–1).
    static let jpegQuality = 0.8

    /// Downscales and re-encodes an image off the main actor.
    ///
    /// - Parameter data: Encoded image data in any format ImageIO reads (HEIC, JPEG, PNG…).
    /// - Returns: JPEG data no larger than ``maximumPixelSize`` on its longest edge, or `nil` if the data
    ///   isn't a readable image.
    @concurrent
    static func storedJPEG(from data: Data) async -> Data? {
        downscaledJPEG(from: data)
    }

    /// Synchronous core of ``storedJPEG(from:)``.
    ///
    /// - Parameter data: Encoded image data.
    /// - Returns: Downscaled JPEG data, or `nil` if the data isn't a readable image.
    static func downscaledJPEG(from data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maximumPixelSize,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary) else {
            return nil
        }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil)
        else { return nil }
        let encodeOptions: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: jpegQuality]
        CGImageDestinationAddImage(destination, image, encodeOptions as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return output as Data
    }
}
