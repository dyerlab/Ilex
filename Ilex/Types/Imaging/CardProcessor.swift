//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CardProcessor.swift
//  Ilex
//
//  Photo of a card → markers → straightened leaf area at a fixed scale → one
//  cut-out per leaf with its area and outline in card millimetres. Markers are
//  found on a small copy for speed; straightening samples the full photo. Runs off
//  the main actor.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreGraphics
import Foundation

/// Turns a photo of a card of leaves into leaf cut-outs.
nonisolated enum CardProcessor {
    /// Scale of the straightened card and of the leaf cut-outs.
    static let pixelsPerMM = 10.0
    /// Longest edge the photo is decoded at.
    static let decodeSize = 3200
    /// Longest edge markers are searched at.
    static let detectionSize = 1600
    /// Margin around each leaf cut-out, in millimetres.
    static let cutoutMarginMM = 3.0
    /// JPEG quality of the cut-outs.
    static let cutoutQuality = 0.9
    /// Below this many photo pixels per millimetre the card was too far away for fine detail.
    static let minimumSourceScale = 4.0

    /// One leaf cut out of the card.
    struct CutLeaf: Sendable {
        /// JPEG of the leaf with a margin of card around it.
        let imageData: Data
        /// Leaf area in square millimetres (outline area, holes included).
        let areaMM2: Double
        /// Outline as JSON `[[x, y], …]` in card millimetres.
        let outlineJSON: String
        /// True when the leaf ran off the leaf area, so part may be missing.
        let touchesEdge: Bool
    }

    /// The outcome of processing one photo.
    struct Result: Sendable {
        /// Corners whose markers were found.
        let markersFound: [CardCorner]
        /// Leaves in reading order; empty when the markers weren't all found.
        let leaves: [CutLeaf]
        /// Scale of the cut-outs; `0` when the card couldn't be straightened.
        let pixelsPerMM: Double
        /// Photo pixels per millimetre of card, a measure of how close the photo was.
        let sourceScale: Double
        /// What happened, for the collector.
        let note: String
    }

    /// Processes a photo off the main actor.
    ///
    /// - Parameters:
    ///   - data: The photo as taken.
    ///   - card: The card described by the tree's protocol.
    /// - Returns: The result, or `nil` if the data isn't a readable image.
    @concurrent
    static func process(_ data: Data, card: CardSpec) async -> Result? {
        guard let image = RGBAImage.decode(data, maxPixelSize: decodeSize) else { return nil }
        return process(image, card: card)
    }

    /// Processes decoded pixels.
    ///
    /// - Parameters:
    ///   - image: The photo, upright.
    ///   - card: The card described by the tree's protocol.
    /// - Returns: The result.
    static func process(_ image: RGBAImage, card: CardSpec) -> Result {
        let factor = max(1, Int((Double(max(image.width, image.height)) / Double(detectionSize)).rounded(.up)))
        let small = image.luminance.downscaled(by: factor)
        let markers = MarkerDetector.detect(in: small, card: card)
        let found = markers.map(\.corner)
        let missing = CardCorner.allCases.filter { !found.contains($0) }
        guard missing.isEmpty else {
            let note = String(localized: """
                Found \(found.count) of 4 corner markers. Retake with the whole card in view, \
                flat, without glare on the markers.
                """)
            return Result(markersFound: found, leaves: [], pixelsPerMM: 0, sourceScale: 0, note: note)
        }

        var cardPoints: [CGPoint] = []
        var imagePoints: [CGPoint] = []
        for marker in markers {
            guard let spec = card.markers.first(where: { $0.corner == marker.corner }), spec.centerMM.count == 2
            else { continue }
            cardPoints.append(CGPoint(x: spec.centerMM[0], y: spec.centerMM[1]))
            imagePoints.append(CGPoint(x: Double(marker.center.x) * Double(factor),
                                       y: Double(marker.center.y) * Double(factor)))
        }
        guard let cardToImage = Homography(from: cardPoints, to: imagePoints) else {
            return Result(markersFound: found, leaves: [], pixelsPerMM: 0, sourceScale: 0,
                          note: String(localized: "The markers are in an impossible arrangement. Retake the photo."))
        }
        let sourceScale = scale(cardPoints: cardPoints, imagePoints: imagePoints)
        let area = card.leafArea
        let straightened = straighten(image, cardToImage: cardToImage, area: area)
        let segments = LeafSegmenter.segment(straightened, pixelsPerMM: pixelsPerMM)
        let leaves = segments.compactMap { cutout($0, from: straightened, area: area) }

        var note = String(localized: "Cut out \(leaves.count) leaves.")
        if sourceScale < minimumSourceScale {
            note += " " + String(localized: "The card is small in the photo; move closer for sharper leaves.")
        }
        if leaves.contains(where: \.touchesEdge) {
            note += " " + String(localized: "Some leaves run past the guides and may be cut off.")
        }
        return Result(markersFound: found, leaves: leaves, pixelsPerMM: pixelsPerMM, sourceScale: sourceScale,
                      note: note)
    }

    /// Resamples the leaf area of the card into a top-down image at ``pixelsPerMM``.
    ///
    /// - Parameters:
    ///   - image: The photo.
    ///   - cardToImage: Maps card millimetres to photo pixels.
    ///   - area: The part of the card to keep, in millimetres.
    /// - Returns: The straightened image.
    static func straighten(_ image: RGBAImage, cardToImage: Homography, area: CGRect) -> RGBAImage {
        let width = Int((Double(area.width) * pixelsPerMM).rounded())
        let height = Int((Double(area.height) * pixelsPerMM).rounded())
        var output = [UInt8](repeating: 255, count: width * height * 4)
        var rgb: (UInt8, UInt8, UInt8) = (255, 255, 255)
        for row in 0..<height {
            let y = Double(area.minY) + (Double(row) + 0.5) / pixelsPerMM
            for column in 0..<width {
                let x = Double(area.minX) + (Double(column) + 0.5) / pixelsPerMM
                let source = cardToImage.apply(CGPoint(x: x, y: y))
                image.sample(x: Double(source.x), y: Double(source.y), into: &rgb)
                let base = (row * width + column) * 4
                output[base] = rgb.0
                output[base + 1] = rgb.1
                output[base + 2] = rgb.2
            }
        }
        return RGBAImage(width: width, height: height, pixels: output)
    }

    // MARK: - Private

    /// Mean photo pixels per card millimetre along the card's top and left edges.
    private static func scale(cardPoints: [CGPoint], imagePoints: [CGPoint]) -> Double {
        func distance(_ a: CGPoint, _ b: CGPoint) -> Double {
            hypot(Double(a.x - b.x), Double(a.y - b.y))
        }
        var ratios: [Double] = []
        for first in 0..<cardPoints.count {
            for second in (first + 1)..<cardPoints.count {
                let cardDistance = distance(cardPoints[first], cardPoints[second])
                if cardDistance > 0 {
                    ratios.append(distance(imagePoints[first], imagePoints[second]) / cardDistance)
                }
            }
        }
        return ratios.isEmpty ? 0 : ratios.reduce(0, +) / Double(ratios.count)
    }

    private static func cutout(_ segment: SegmentedLeaf, from image: RGBAImage, area: CGRect) -> CutLeaf? {
        let margin = cutoutMarginMM * pixelsPerMM
        let bounds = segment.bounds.insetBy(dx: -margin, dy: -margin)
            .intersection(CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard !bounds.isEmpty else { return nil }
        let crop = image.cropped(x: Int(bounds.minX), y: Int(bounds.minY),
                                 width: Int(bounds.width), height: Int(bounds.height))
        guard let jpeg = crop.jpegData(quality: cutoutQuality) else { return nil }
        let outline = segment.outline.map { point in
            [Double(area.minX) + Double(point.x) / pixelsPerMM, Double(area.minY) + Double(point.y) / pixelsPerMM]
                .map { ($0 * 10).rounded() / 10 }
        }
        let json = (try? JSONEncoder().encode(outline)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        return CutLeaf(imageData: jpeg,
                    areaMM2: Double(segment.pixelCount) / (pixelsPerMM * pixelsPerMM),
                    outlineJSON: json,
                    touchesEdge: segment.touchesEdge)
    }
}
