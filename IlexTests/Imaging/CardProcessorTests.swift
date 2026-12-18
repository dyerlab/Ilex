//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CardProcessorTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreGraphics
import Foundation
import Testing
@testable import Ilex

/// Tests the card pipeline on synthetic photos of the holly card.
struct CardProcessorTests {
    private let card: CardSpec

    init() throws {
        card = try #require(ProtocolLibrary.current.card)
    }

    @Test func homographyMapsItsFourPointsExactly() throws {
        let source = [CGPoint(x: 0, y: 0), CGPoint(x: 10, y: 0), CGPoint(x: 10, y: 10), CGPoint(x: 0, y: 10)]
        let target = [CGPoint(x: 3, y: 5), CGPoint(x: 40, y: 2), CGPoint(x: 44, y: 51), CGPoint(x: 1, y: 47)]
        let homography = try #require(Homography(from: source, to: target))
        for (from, to) in zip(source, target) {
            let mapped = homography.apply(from)
            #expect(abs(mapped.x - to.x) < 1e-6 && abs(mapped.y - to.y) < 1e-6)
        }
    }

    @Test func markerPatternsAreDistinctInEveryRotation() {
        let grids = card.markers.map { $0.bits.map { $0.map { $0 == "#" } } }
        for (index, grid) in grids.enumerated() {
            for (otherIndex, other) in grids.enumerated() where otherIndex != index {
                for rotation in 0..<4 {
                    let rotated = MarkerDetector.rotated(grid, times: rotation)
                    let distance = zip(rotated.joined(), other.joined()).filter { $0 != $1 }.count
                    #expect(distance > 2 * MarkerDetector.maximumBitErrors,
                            "markers \(index) and \(otherIndex) are too alike")
                }
            }
        }
    }

    @Test func findsAllFourMarkersInAnObliquePhoto() {
        let photo = SyntheticCard.photograph(SyntheticCard.page(card: card),
                                             corners: SyntheticCard.obliqueCorners,
                                             size: SyntheticCard.photoSize)
        let markers = MarkerDetector.detect(in: photo.luminance, card: card)
        #expect(Set(markers.map(\.corner)) == Set(CardCorner.allCases))
    }

    @Test func cutsOutEachLeafWithItsArea() throws {
        let leaves = SyntheticCard.defaultLeaves
        let photo = SyntheticCard.photograph(SyntheticCard.page(card: card, leaves: leaves),
                                             corners: SyntheticCard.obliqueCorners,
                                             size: SyntheticCard.photoSize)
        let result = CardProcessor.process(photo, card: card)
        #expect(result.markersFound.count == 4)
        try #require(result.leaves.count == leaves.count)
        // Reading order: the top row left to right, then the lower leaf.
        for (found, expected) in zip(result.leaves, leaves) {
            let error = abs(found.areaMM2 - expected.areaMM2) / expected.areaMM2
            #expect(error < 0.05, "area \(found.areaMM2) vs \(expected.areaMM2)")
            #expect(!found.touchesEdge)
            #expect(found.imageData.prefix(2) == Data([0xFF, 0xD8]))
        }
        #expect(result.pixelsPerMM == CardProcessor.pixelsPerMM)
    }

    @Test func outlinesAreInCardMillimetresAroundTheLeaf() throws {
        let leaf = SyntheticCard.defaultLeaves[0]
        let photo = SyntheticCard.photograph(SyntheticCard.page(card: card, leaves: [leaf]),
                                             corners: SyntheticCard.obliqueCorners,
                                             size: SyntheticCard.photoSize)
        let found = try #require(CardProcessor.process(photo, card: card).leaves.first)
        let points = try JSONDecoder().decode([[Double]].self, from: Data(found.outlineJSON.utf8))
        #expect(points.count > 20)
        for point in points {
            let dx = (point[0] - Double(leaf.center.x)) / leaf.radiusX
            let dy = (point[1] - Double(leaf.center.y)) / leaf.radiusY
            let radius = (dx * dx + dy * dy).squareRoot()
            #expect((0.9...1.1).contains(radius), "outline point \(point) is off the ellipse")
        }
    }

    @Test func worksWithThePhoneTurnedSideways() {
        // The same card photographed in landscape: page top-left lands at the photo's top-right.
        let corners = [CGPoint(x: 1930, y: 150), CGPoint(x: 1880, y: 1420),
                       CGPoint(x: 120, y: 1380), CGPoint(x: 170, y: 110)]
        let photo = SyntheticCard.photograph(SyntheticCard.page(card: card),
                                             corners: corners,
                                             size: CGSize(width: 2048, height: 1536))
        let result = CardProcessor.process(photo, card: card)
        #expect(result.markersFound.count == 4)
        #expect(result.leaves.count == SyntheticCard.defaultLeaves.count)
    }

    @Test func aMissingMarkerStopsProcessingWithAReason() {
        let photo = SyntheticCard.photograph(SyntheticCard.page(card: card, omit: .bottomLeft),
                                             corners: SyntheticCard.obliqueCorners,
                                             size: SyntheticCard.photoSize)
        let result = CardProcessor.process(photo, card: card)
        #expect(result.markersFound.count == 3)
        #expect(!result.markersFound.contains(.bottomLeft))
        #expect(result.leaves.isEmpty)
        #expect(result.note.contains("3 of 4"))
    }

    @Test func holesInsideALeafAreFilled() {
        var mask = [Bool](repeating: false, count: 100)
        for y in 2..<8 { for x in 2..<8 { mask[y * 10 + x] = true } }
        mask[5 * 10 + 5] = false
        LeafSegmenter.fillHoles(&mask, width: 10, height: 10)
        #expect(mask[55])
        #expect(!mask[0])
    }
}
