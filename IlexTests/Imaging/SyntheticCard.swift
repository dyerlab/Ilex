//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SyntheticCard.swift
//  IlexTests
//
//  Draws the protocol's card with elliptical "leaves" of known area, then
//  photographs it in perspective, so the pipeline can be tested before real
//  photos exist.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreGraphics
import Foundation
@testable import Ilex

/// A drawn card and a perspective "photo" of it.
struct SyntheticCard {
    /// An ellipse leaf in card millimetres.
    struct EllipseLeaf {
        let center: CGPoint
        let radiusX: Double
        let radiusY: Double

        var areaMM2: Double { Double.pi * radiusX * radiusY }
    }

    /// Distance from the page's top-left to the top-left marker's centre, in millimetres (1 inch).
    static let markerInset = 25.4
    /// Letter page in millimetres.
    static let pageSize = CGSize(width: 215.9, height: 279.4)
    /// Leaf colour: a dark holly green.
    static let leafColour: (UInt8, UInt8, UInt8) = (38, 82, 36)

    /// Leaves spread over the leaf area.
    static let defaultLeaves = [
        EllipseLeaf(center: CGPoint(x: 30, y: 70), radiusX: 14, radiusY: 32),
        EllipseLeaf(center: CGPoint(x: 90, y: 70), radiusX: 15, radiusY: 30),
        EllipseLeaf(center: CGPoint(x: 140, y: 75), radiusX: 13, radiusY: 28),
        EllipseLeaf(center: CGPoint(x: 60, y: 160), radiusX: 30, radiusY: 14),
    ]

    /// Renders the flat page at a scale.
    ///
    /// - Parameters:
    ///   - card: Card to draw.
    ///   - leaves: Leaves in card millimetres.
    ///   - pixelsPerMM: Scale of the page.
    ///   - omit: A marker to leave off.
    /// - Returns: The page.
    static func page(card: CardSpec,
                     leaves: [EllipseLeaf] = defaultLeaves,
                     pixelsPerMM: Double = 6,
                     omit: CardCorner? = nil) -> RGBAImage {
        let width = Int(pageSize.width * pixelsPerMM)
        let height = Int(pageSize.height * pixelsPerMM)
        var image = RGBAImage(width: width, height: height, gray: 245)
        func set(_ x: Int, _ y: Int, _ colour: (UInt8, UInt8, UInt8)) {
            guard x >= 0, y >= 0, x < width, y < height else { return }
            let base = (y * width + x) * 4
            image.pixels[base] = colour.0
            image.pixels[base + 1] = colour.1
            image.pixels[base + 2] = colour.2
        }
        let cell = card.markerSizeMM / 6
        for marker in card.markers where marker.corner != omit {
            let left = marker.centerMM[0] + markerInset - card.markerSizeMM / 2
            let top = marker.centerMM[1] + markerInset - card.markerSizeMM / 2
            for row in 0..<6 {
                for column in 0..<6 {
                    let isBorder = row == 0 || column == 0 || row == 5 || column == 5
                    let isBlack = isBorder || Array(marker.bits[row - 1])[column - 1] == "#"
                    guard isBlack else { continue }
                    let x0 = Int(((left + Double(column) * cell) * pixelsPerMM).rounded())
                    let x1 = Int(((left + Double(column + 1) * cell) * pixelsPerMM).rounded())
                    let y0 = Int(((top + Double(row) * cell) * pixelsPerMM).rounded())
                    let y1 = Int(((top + Double(row + 1) * cell) * pixelsPerMM).rounded())
                    for y in y0..<y1 { for x in x0..<x1 { set(x, y, (10, 10, 10)) } }
                }
            }
        }
        for leaf in leaves {
            let cx = (Double(leaf.center.x) + markerInset) * pixelsPerMM
            let cy = (Double(leaf.center.y) + markerInset) * pixelsPerMM
            let rx = leaf.radiusX * pixelsPerMM
            let ry = leaf.radiusY * pixelsPerMM
            for y in Int(cy - ry)...Int(cy + ry) {
                for x in Int(cx - rx)...Int(cx + rx) {
                    let dx = (Double(x) + 0.5 - cx) / rx
                    let dy = (Double(y) + 0.5 - cy) / ry
                    if dx * dx + dy * dy <= 1 { set(x, y, leafColour) }
                }
            }
        }
        return image
    }

    /// Photographs a page: its corners land on the given photo points, the rest is a gray table.
    ///
    /// - Parameters:
    ///   - page: The flat page.
    ///   - corners: Photo positions of the page's top-left, top-right, bottom-right and bottom-left.
    ///   - size: Photo size.
    /// - Returns: The photo.
    static func photograph(_ page: RGBAImage, corners: [CGPoint], size: CGSize) -> RGBAImage {
        let width = Int(size.width)
        let height = Int(size.height)
        let pageCorners = [CGPoint(x: 0, y: 0), CGPoint(x: page.width, y: 0),
                           CGPoint(x: page.width, y: page.height), CGPoint(x: 0, y: page.height)]
        guard let photoToPage = Homography(from: corners, to: pageCorners) else { fatalError("bad corners") }
        var photo = RGBAImage(width: width, height: height, gray: 110)
        var rgb: (UInt8, UInt8, UInt8) = (0, 0, 0)
        for y in 0..<height {
            for x in 0..<width {
                let point = photoToPage.apply(CGPoint(x: Double(x) + 0.5, y: Double(y) + 0.5))
                guard point.x >= 1, point.y >= 1, point.x < CGFloat(page.width - 1), point.y < CGFloat(page.height - 1)
                else { continue }
                page.sample(x: Double(point.x), y: Double(point.y), into: &rgb)
                let base = (y * width + x) * 4
                photo.pixels[base] = rgb.0
                photo.pixels[base + 1] = rgb.1
                photo.pixels[base + 2] = rgb.2
            }
        }
        return photo
    }

    /// A page photographed from slightly off-centre: a mild keystone and tilt.
    static let obliqueCorners = [CGPoint(x: 160, y: 110), CGPoint(x: 1380, y: 170),
                                 CGPoint(x: 1450, y: 1900), CGPoint(x: 90, y: 1840)]
    /// The photo size for ``obliqueCorners``.
    static let photoSize = CGSize(width: 1536, height: 2048)
}
