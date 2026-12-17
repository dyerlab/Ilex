//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  PhotoProcessorTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import ImageIO
import Testing
import UIKit
@testable import Ilex

/// Tests for photo downscaling and re-encoding.
struct PhotoProcessorTests {
    private func pngData(width: Int, height: Int) throws -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format)
        let image = renderer.image { context in
            UIColor.systemGreen.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
        return try #require(image.pngData())
    }

    private func pixelSize(of data: Data) throws -> (width: Int, height: Int, type: String) {
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        let width = try #require(properties[kCGImagePropertyPixelWidth] as? Int)
        let height = try #require(properties[kCGImagePropertyPixelHeight] as? Int)
        let type = try #require(CGImageSourceGetType(source) as String?)
        return (width, height, type)
    }

    @Test func largePhotoIsDownscaledToTheLimitAndKeepsItsShape() async throws {
        let jpeg = try #require(await PhotoProcessor.storedJPEG(from: pngData(width: 4000, height: 3000)))
        let size = try pixelSize(of: jpeg)
        #expect(size.width == PhotoProcessor.maximumPixelSize)
        #expect(size.height == 1536)
        #expect(size.type == "public.jpeg")
    }

    @Test func smallPhotoIsNotEnlarged() async throws {
        let jpeg = try #require(await PhotoProcessor.storedJPEG(from: pngData(width: 800, height: 600)))
        let size = try pixelSize(of: jpeg)
        #expect(size.width == 800)
        #expect(size.height == 600)
    }

    @Test func unreadableDataGivesNil() async {
        #expect(await PhotoProcessor.storedJPEG(from: Data("not an image".utf8)) == nil)
    }
}
