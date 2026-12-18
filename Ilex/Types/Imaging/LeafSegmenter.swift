//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LeafSegmenter.swift
//  Ilex
//
//  Separates leaves from the card in a straightened image. A pixel is leaf when it
//  is much darker than the paper, or clearly green and somewhat darker; paper
//  brightness is measured from the image itself, so exposure doesn't matter. Glare
//  on the glossy cuticle leaves bright gaps inside a leaf, which hole filling
//  closes; for the same reason chewing holes count as leaf area for now (the area
//  is the outline's). The printed guides are light gray and thin, and opening plus
//  the minimum area remove them. This is the first, rule-based pass; real photos
//  will tune the thresholds, and a learned cut-out can replace it later.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreGraphics
import Foundation

/// One leaf found in a straightened card image.
nonisolated struct SegmentedLeaf: Sendable {
    /// Bounding box in image pixels.
    let bounds: CGRect
    /// Leaf pixels (holes filled).
    let pixelCount: Int
    /// Outline in image pixels, in order around the leaf, thinned to at most ``LeafSegmenter/outlinePoints``.
    let outline: [CGPoint]
    /// Centre of mass in image pixels.
    let centroid: CGPoint
    /// True when the leaf runs off the edge of the leaf area, so part of it may be missing.
    let touchesEdge: Bool
}

/// Finds leaves on a straightened card.
nonisolated enum LeafSegmenter {
    /// A leaf pixel is at most this fraction of the paper's brightness…
    static let darkFraction = 0.62
    /// …or green, with at least this saturation and at most ``greenBrightnessFraction`` of the paper's brightness.
    static let greenSaturation = 0.22
    /// Brightness limit for green pixels, as a fraction of the paper's.
    static let greenBrightnessFraction = 0.92
    /// Smallest leaf kept, in square millimetres.
    static let minimumAreaMM2 = 80.0
    /// Most leaves returned from one card; more means the image is probably not a card of leaves.
    static let maximumLeaves = 60
    /// Most points kept in an outline.
    static let outlinePoints = 240

    /// Finds the leaves in a straightened card image.
    ///
    /// - Parameters:
    ///   - image: The straightened leaf area.
    ///   - pixelsPerMM: Scale of the image.
    /// - Returns: Leaves in reading order: top to bottom in rows, left to right within a row.
    static func segment(_ image: RGBAImage, pixelsPerMM: Double) -> [SegmentedLeaf] {
        let width = image.width
        let height = image.height
        var mask = leafMask(image)
        let openingRadius = max(1, Int((0.3 * pixelsPerMM).rounded()))
        mask = dilate(erode(mask, width: width, height: height, radius: openingRadius),
                      width: width, height: height, radius: openingRadius)
        fillHoles(&mask, width: width, height: height)
        let minimumPixels = Int(minimumAreaMM2 * pixelsPerMM * pixelsPerMM)
        let leaves = components(mask, width: width, height: height, minimumPixels: minimumPixels)
        return readingOrder(leaves, rowHeight: 25 * pixelsPerMM).prefix(maximumLeaves).map { $0 }
    }

    // MARK: - Mask

    /// True for pixels that look like leaf rather than paper.
    static func leafMask(_ image: RGBAImage) -> [Bool] {
        let count = image.width * image.height
        var histogram = [Int](repeating: 0, count: 256)
        var brightness = [UInt8](repeating: 0, count: count)
        image.pixels.withUnsafeBufferPointer { pixels in
            for index in 0..<count {
                let base = index * 4
                let value = max(pixels[base], pixels[base + 1], pixels[base + 2])
                brightness[index] = value
                histogram[Int(value)] += 1
            }
        }
        // Paper fills most of the card: take the 80th percentile of brightness as its level.
        var seen = 0
        var paper = 255
        for value in 0..<256 {
            seen += histogram[value]
            if seen >= count * 8 / 10 {
                paper = max(value, 1)
                break
            }
        }
        let darkLimit = Double(paper) * darkFraction
        let greenLimit = Double(paper) * greenBrightnessFraction
        var mask = [Bool](repeating: false, count: count)
        image.pixels.withUnsafeBufferPointer { pixels in
            for index in 0..<count {
                let value = Double(brightness[index])
                if value < darkLimit {
                    mask[index] = true
                    continue
                }
                guard value < greenLimit, value > 0 else { continue }
                let base = index * 4
                let red = Double(pixels[base])
                let green = Double(pixels[base + 1])
                let blue = Double(pixels[base + 2])
                let saturation = (value - min(red, green, blue)) / value
                mask[index] = saturation >= greenSaturation && green >= red && green >= blue * 0.9
            }
        }
        return mask
    }

    // MARK: - Morphology

    /// Square erosion: a pixel stays only if every pixel within `radius` is set.
    static func erode(_ mask: [Bool], width: Int, height: Int, radius: Int) -> [Bool] {
        // Separable: rows then columns, each via a running count of unset pixels.
        let horizontal = runFilter(mask, width: width, height: height, radius: radius, horizontal: true, keepIfAll: true)
        return runFilter(horizontal, width: width, height: height, radius: radius, horizontal: false, keepIfAll: true)
    }

    /// Square dilation: a pixel is set if any pixel within `radius` is set.
    static func dilate(_ mask: [Bool], width: Int, height: Int, radius: Int) -> [Bool] {
        let horizontal = runFilter(mask, width: width, height: height, radius: radius, horizontal: true, keepIfAll: false)
        return runFilter(horizontal, width: width, height: height, radius: radius, horizontal: false, keepIfAll: false)
    }

    private static func runFilter(_ mask: [Bool],
                                  width: Int,
                                  height: Int,
                                  radius: Int,
                                  horizontal: Bool,
                                  keepIfAll: Bool) -> [Bool] {
        var output = [Bool](repeating: false, count: mask.count)
        let lines = horizontal ? height : width
        let length = horizontal ? width : height
        for line in 0..<lines {
            func index(_ position: Int) -> Int {
                horizontal ? line * width + position : position * width + line
            }
            // Count of set pixels in the window [position - radius, position + radius], clamped.
            var setCount = 0
            for position in 0..<min(length, radius + 1) where mask[index(position)] {
                setCount += 1
            }
            for position in 0..<length {
                let windowStart = max(0, position - radius)
                let windowEnd = min(length - 1, position + radius)
                let windowSize = windowEnd - windowStart + 1
                output[index(position)] = keepIfAll ? setCount == windowSize : setCount > 0
                let leaving = position - radius
                if leaving >= 0, mask[index(leaving)] { setCount -= 1 }
                let entering = position + radius + 1
                if entering < length, mask[index(entering)] { setCount += 1 }
            }
        }
        return output
    }

    /// Sets every unset pixel that can't reach the image edge through unset pixels.
    static func fillHoles(_ mask: inout [Bool], width: Int, height: Int) {
        var outside = [Bool](repeating: false, count: mask.count)
        var stack: [Int] = []
        func seed(_ index: Int) {
            if !mask[index] && !outside[index] {
                outside[index] = true
                stack.append(index)
            }
        }
        for x in 0..<width {
            seed(x)
            seed((height - 1) * width + x)
        }
        for y in 0..<height {
            seed(y * width)
            seed(y * width + width - 1)
        }
        while let index = stack.popLast() {
            let x = index % width
            let y = index / width
            if x > 0 { seed(index - 1) }
            if x + 1 < width { seed(index + 1) }
            if y > 0 { seed(index - width) }
            if y + 1 < height { seed(index + width) }
        }
        for index in 0..<mask.count where !mask[index] && !outside[index] {
            mask[index] = true
        }
    }

    // MARK: - Components

    /// 8-connected regions of at least `minimumPixels`.
    static func components(_ mask: [Bool], width: Int, height: Int, minimumPixels: Int) -> [SegmentedLeaf] {
        var visited = [Bool](repeating: false, count: mask.count)
        var leaves: [SegmentedLeaf] = []
        var stack: [Int] = []
        for start in 0..<mask.count where mask[start] && !visited[start] {
            var count = 0
            var sumX = 0, sumY = 0
            var minX = width, maxX = 0, minY = height, maxY = 0
            visited[start] = true
            stack.append(start)
            while let index = stack.popLast() {
                count += 1
                let x = index % width
                let y = index / width
                sumX += x; sumY += y
                minX = min(minX, x); maxX = max(maxX, x)
                minY = min(minY, y); maxY = max(maxY, y)
                for dy in -1...1 {
                    let ny = y + dy
                    guard ny >= 0, ny < height else { continue }
                    for dx in -1...1 where dx != 0 || dy != 0 {
                        let nx = x + dx
                        guard nx >= 0, nx < width else { continue }
                        let neighbour = ny * width + nx
                        if mask[neighbour] && !visited[neighbour] {
                            visited[neighbour] = true
                            stack.append(neighbour)
                        }
                    }
                }
            }
            guard count >= minimumPixels else { continue }
            let outline = traceOutline(mask, width: width, height: height, start: start)
            leaves.append(SegmentedLeaf(
                bounds: CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1),
                pixelCount: count,
                outline: thinned(outline, to: outlinePoints),
                centroid: CGPoint(x: Double(sumX) / Double(count) + 0.5, y: Double(sumY) / Double(count) + 0.5),
                touchesEdge: minX == 0 || minY == 0 || maxX == width - 1 || maxY == height - 1))
        }
        return leaves
    }

    /// Moore-neighbour trace of a region's outer boundary from its first pixel in scan order.
    static func traceOutline(_ mask: [Bool], width: Int, height: Int, start: Int) -> [CGPoint] {
        // Clockwise neighbours starting west, in image coordinates (y down).
        let offsets = [(-1, 0), (-1, -1), (0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1)]
        func isSet(_ x: Int, _ y: Int) -> Bool {
            x >= 0 && y >= 0 && x < width && y < height && mask[y * width + x]
        }
        let startX = start % width
        let startY = start / width
        var points = [CGPoint(x: startX, y: startY)]
        var x = startX, y = startY
        // The search starts at a known background neighbour (the backtrack). The start pixel is the
        // region's first in scan order, so its west neighbour is background.
        var direction = 0
        let limit = 4 * (width + height) * 8
        for _ in 0..<limit {
            var found = false
            for step in 1...8 {
                let candidate = (direction + step) % 8
                let (dx, dy) = offsets[candidate]
                if isSet(x + dx, y + dy) {
                    // The neighbour checked just before this one is background: it becomes the backtrack,
                    // expressed as a direction from the new pixel.
                    let (bx, by) = offsets[(candidate + 7) % 8]
                    let back = (bx - dx, by - dy)
                    direction = offsets.firstIndex { $0 == back } ?? 0
                    x += dx
                    y += dy
                    found = true
                    break
                }
            }
            guard found else { break }
            if x == startX && y == startY { break }
            points.append(CGPoint(x: x, y: y))
        }
        return points
    }

    /// Every n-th point so at most `limit` remain.
    static func thinned(_ points: [CGPoint], to limit: Int) -> [CGPoint] {
        guard points.count > limit else { return points }
        let step = Double(points.count) / Double(limit)
        return (0..<limit).map { points[Int(Double($0) * step)] }
    }

    /// Sorts leaves into rows of about `rowHeight` pixels, then left to right.
    static func readingOrder(_ leaves: [SegmentedLeaf], rowHeight: Double) -> [SegmentedLeaf] {
        let byTop = leaves.sorted { $0.centroid.y < $1.centroid.y }
        var rows: [[SegmentedLeaf]] = []
        for leaf in byTop {
            if let rowStart = rows.last?.first?.centroid.y, Double(leaf.centroid.y - rowStart) < rowHeight {
                rows[rows.count - 1].append(leaf)
            } else {
                rows.append([leaf])
            }
        }
        return rows.flatMap { $0.sorted { $0.centroid.x < $1.centroid.x } }
    }
}
