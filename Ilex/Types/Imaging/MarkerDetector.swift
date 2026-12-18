//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MarkerDetector.swift
//  Ilex
//
//  Finds the card's corner markers without knowing which marker library drew them:
//  the protocol lists each marker's 4 × 4 bits. Steps: threshold against the local
//  mean (so shade and sun on one card both work), take each dark blob of plausible
//  size and squareness, find its four corners, read its 6 × 6 cells through the
//  perspective of those corners, and match the inner 4 × 4 to a protocol marker in
//  any of four rotations. A marker's centre is where its diagonals cross, which is
//  exact under perspective.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreGraphics
import Foundation

/// A card marker found in an image.
nonisolated struct DetectedMarker: Sendable {
    /// Which card corner it is.
    let corner: CardCorner
    /// Centre in image pixels.
    let center: CGPoint
    /// Its four outer corners in image pixels, in order around the square.
    let quad: [CGPoint]
    /// Bits that disagreed with the protocol's pattern (0 or 1).
    let bitErrors: Int
}

/// Finds and identifies a card's corner markers.
nonisolated enum MarkerDetector {
    /// Cells across a marker, border included.
    static let gridSize = 6
    /// Bit errors tolerated when matching a marker.
    static let maximumBitErrors = 1
    /// Border cells that may read light (glare) before a blob is rejected.
    static let maximumBorderErrors = 2

    /// Finds the card's markers.
    ///
    /// - Parameters:
    ///   - image: Grayscale image to search, ideally 1200–2000 px on its long edge.
    ///   - card: The card whose markers to look for.
    /// - Returns: At most one marker per corner, the best match where several blobs fit.
    static func detect(in image: GrayImage, card: CardSpec) -> [DetectedMarker] {
        let dark = threshold(image)
        var best: [CardCorner: DetectedMarker] = [:]
        for blob in candidateBlobs(dark, width: image.width, height: image.height) {
            guard let quad = corners(of: blob, width: image.width),
                  let marker = identify(quad: quad, in: image, card: card) else { continue }
            if let existing = best[marker.corner], existing.bitErrors <= marker.bitErrors { continue }
            best[marker.corner] = marker
        }
        return CardCorner.allCases.compactMap { best[$0] }
    }

    // MARK: - Thresholding

    /// Marks pixels clearly darker than the mean of a large window around them.
    static func threshold(_ image: GrayImage) -> [Bool] {
        let width = image.width
        let height = image.height
        let radius = max(8, max(width, height) / 16)
        // Integral image with a zero row and column in front.
        let stride = width + 1
        var integral = [Int](repeating: 0, count: stride * (height + 1))
        for row in 0..<height {
            var rowSum = 0
            for column in 0..<width {
                rowSum += Int(image.pixels[row * width + column])
                let above: Int = integral[row * stride + column + 1]
                integral[(row + 1) * stride + column + 1] = above + rowSum
            }
        }
        var dark = [Bool](repeating: false, count: width * height)
        for row in 0..<height {
            let top = max(0, row - radius)
            let bottom = min(height, row + radius + 1)
            for column in 0..<width {
                let left = max(0, column - radius)
                let right = min(width, column + radius + 1)
                let bottomRight: Int = integral[bottom * stride + right]
                let topRight: Int = integral[top * stride + right]
                let bottomLeft: Int = integral[bottom * stride + left]
                let topLeft: Int = integral[top * stride + left]
                let area: Int = (bottom - top) * (right - left)
                let mean: Int = (bottomRight - topRight - bottomLeft + topLeft) / area
                let value = Int(image.pixels[row * width + column])
                dark[row * width + column] = value * 100 < mean * 70
            }
        }
        return dark
    }

    // MARK: - Blobs

    /// Dark 4-connected blobs whose size, shape and fill could be a marker; each is its pixel indices.
    static func candidateBlobs(_ dark: [Bool], width: Int, height: Int) -> [[Int]] {
        let longEdge = max(width, height)
        let minimumSide = max(10, longEdge / 60)
        let maximumSide = longEdge / 4
        var visited = [Bool](repeating: false, count: dark.count)
        var blobs: [[Int]] = []
        var stack: [Int] = []
        for start in 0..<dark.count where dark[start] && !visited[start] {
            var pixels: [Int] = []
            var minX = width, maxX = 0, minY = height, maxY = 0
            stack.append(start)
            visited[start] = true
            while let index = stack.popLast() {
                pixels.append(index)
                let x = index % width
                let y = index / width
                minX = min(minX, x); maxX = max(maxX, x)
                minY = min(minY, y); maxY = max(maxY, y)
                if x > 0, dark[index - 1], !visited[index - 1] { visited[index - 1] = true; stack.append(index - 1) }
                if x + 1 < width, dark[index + 1], !visited[index + 1] {
                    visited[index + 1] = true; stack.append(index + 1)
                }
                if y > 0, dark[index - width], !visited[index - width] {
                    visited[index - width] = true; stack.append(index - width)
                }
                if y + 1 < height, dark[index + width], !visited[index + width] {
                    visited[index + width] = true; stack.append(index + width)
                }
            }
            let blobWidth = maxX - minX + 1
            let blobHeight = maxY - minY + 1
            guard blobWidth >= minimumSide, blobHeight >= minimumSide,
                  blobWidth <= maximumSide, blobHeight <= maximumSide else { continue }
            let aspect = Double(blobWidth) / Double(blobHeight)
            let fill = Double(pixels.count) / Double(blobWidth * blobHeight)
            guard (0.4...2.5).contains(aspect), (0.2...0.97).contains(fill) else { continue }
            blobs.append(pixels)
        }
        return blobs
    }

    /// The four outer corners of a square-ish blob, in order around it, whatever its rotation.
    ///
    /// The first corner is the pixel farthest from the centroid, the third the pixel farthest
    /// from the first, and the other two the pixels farthest from that diagonal on either side.
    static func corners(of blob: [Int], width: Int) -> [CGPoint]? {
        guard blob.count >= 16 else { return nil }
        let points = blob.map { CGPoint(x: Double($0 % width) + 0.5, y: Double($0 / width) + 0.5) }
        let count = Double(points.count)
        let centroid = CGPoint(x: points.map(\.x).reduce(0, +) / count, y: points.map(\.y).reduce(0, +) / count)
        func distanceSquared(_ a: CGPoint, _ b: CGPoint) -> Double {
            let dx = Double(a.x - b.x), dy = Double(a.y - b.y)
            return dx * dx + dy * dy
        }
        guard let first = points.max(by: { distanceSquared($0, centroid) < distanceSquared($1, centroid) }),
              let third = points.max(by: { distanceSquared($0, first) < distanceSquared($1, first) }) else { return nil }
        func side(_ point: CGPoint) -> Double {
            Double((third.x - first.x) * (point.y - first.y) - (third.y - first.y) * (point.x - first.x))
        }
        guard let second = points.max(by: { side($0) < side($1) }),
              let fourth = points.min(by: { side($0) < side($1) }),
              side(second) > 0, side(fourth) < 0 else { return nil }
        // Order the corners clockwise as seen on screen (positive shoelace area with y down), so the
        // cells are never read mirrored.
        var quad = [first, second, third, fourth]
        let shoelace = (0..<4).map { index -> Double in
            let a = quad[index], b = quad[(index + 1) % 4]
            return Double(a.x * b.y - b.x * a.y)
        }.reduce(0, +)
        if shoelace < 0 {
            quad.swapAt(1, 3)
        }
        let diagonal = sqrt(distanceSquared(first, third))
        let otherDiagonal = sqrt(distanceSquared(second, fourth))
        guard diagonal > 0, (0.6...1.67).contains(otherDiagonal / diagonal) else { return nil }
        return quad
    }

    // MARK: - Decoding

    /// Reads a quad's cells and matches them to one of the card's markers.
    static func identify(quad: [CGPoint], in image: GrayImage, card: CardSpec) -> DetectedMarker? {
        let n = Double(gridSize)
        let cellSquare = [CGPoint(x: 0, y: 0), CGPoint(x: n, y: 0), CGPoint(x: n, y: n), CGPoint(x: 0, y: n)]
        guard let toImage = Homography(from: cellSquare, to: quad) else { return nil }
        let sideLength = sqrt(Double((quad[0].x - quad[1].x) * (quad[0].x - quad[1].x)
                                     + (quad[0].y - quad[1].y) * (quad[0].y - quad[1].y)))
        let sampleRadius = max(0, Int(sideLength / n / 5))
        var samples = [[Double]](repeating: [Double](repeating: 0, count: gridSize), count: gridSize)
        for row in 0..<gridSize {
            for column in 0..<gridSize {
                let point = toImage.apply(CGPoint(x: Double(column) + 0.5, y: Double(row) + 0.5))
                samples[row][column] = image.mean(aroundX: Double(point.x), y: Double(point.y), radius: sampleRadius)
            }
        }
        let flat = samples.flatMap { $0 }
        guard let low = flat.min(), let high = flat.max(), high - low > 40 else { return nil }
        let cut = (low + high) / 2
        let isDark = samples.map { $0.map { $0 < cut } }

        var borderErrors = 0
        for index in 0..<gridSize {
            for (row, column) in [(0, index), (gridSize - 1, index), (index, 0), (index, gridSize - 1)]
            where !isDark[row][column] {
                borderErrors += 1
            }
        }
        guard borderErrors <= maximumBorderErrors * 2 else { return nil }

        let inner = (1...4).map { row in (1...4).map { column in isDark[row][column] } }
        var bestMatch: (marker: CardMarkerSpec, errors: Int)?
        var ambiguous = false
        for marker in card.markers {
            let expected = marker.bits.map { $0.map { $0 == "#" } }
            guard expected.count == 4, expected.allSatisfy({ $0.count == 4 }) else { continue }
            let errors = (0..<4).map { rotation in
                hammingDistance(rotated(inner, times: rotation), expected)
            }.min() ?? 16
            guard errors <= maximumBitErrors else { continue }
            if let current = bestMatch {
                if errors < current.errors {
                    bestMatch = (marker, errors)
                    ambiguous = false
                } else if errors == current.errors {
                    ambiguous = true
                }
            } else {
                bestMatch = (marker, errors)
            }
        }
        guard let match = bestMatch, !ambiguous,
              let center = intersection(quad[0], quad[2], quad[1], quad[3]) else { return nil }
        return DetectedMarker(corner: match.marker.corner, center: center, quad: quad, bitErrors: match.errors)
    }

    /// A 4 × 4 grid turned clockwise a number of quarter turns.
    static func rotated(_ grid: [[Bool]], times: Int) -> [[Bool]] {
        var result = grid
        for _ in 0..<(times % 4) {
            let size = result.count
            result = (0..<size).map { row in (0..<size).map { column in result[size - 1 - column][row] } }
        }
        return result
    }

    private static func hammingDistance(_ first: [[Bool]], _ second: [[Bool]]) -> Int {
        zip(first.joined(), second.joined()).filter { $0 != $1 }.count
    }

    /// Where line a1–a2 crosses line b1–b2, or `nil` if they are parallel.
    static func intersection(_ a1: CGPoint, _ a2: CGPoint, _ b1: CGPoint, _ b2: CGPoint) -> CGPoint? {
        let d = Double((a1.x - a2.x) * (b1.y - b2.y) - (a1.y - a2.y) * (b1.x - b2.x))
        guard abs(d) > 1e-9 else { return nil }
        let t = Double((a1.x - b1.x) * (b1.y - b2.y) - (a1.y - b1.y) * (b1.x - b2.x)) / d
        return CGPoint(x: Double(a1.x) + t * Double(a2.x - a1.x), y: Double(a1.y) + t * Double(a2.y - a1.y))
    }
}
