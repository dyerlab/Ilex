//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ThumbnailImage.swift
//  Ilex
//
//  Card photos are several megabytes; decoding them whole for a list row would
//  stall scrolling, so rows decode a small copy off the main actor.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import ImageIO
import SwiftUI
import UIKit

/// A small square image decoded in the background from encoded data.
struct ThumbnailImage: View {
    let data: Data?
    var size: CGFloat = Constants.thumbnailSize
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Constants.thumbnailCornerRadius)
                .fill(.quaternary)
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: Constants.thumbnailCornerRadius))
        .accessibilityHidden(true)
        .task(id: data) {
            guard let data else {
                image = nil
                return
            }
            image = await Self.decode(data, maxPixelSize: Int(size * 3))
        }
    }

    @concurrent
    private static func decode(_ data: Data, maxPixelSize: Int) async -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: image)
    }
}
