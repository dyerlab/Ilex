//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Homography.swift
//  Ilex
//
//  A plane-to-plane perspective map fitted to four point pairs, used both to read
//  a marker's cells and to straighten the card from its four marker centres.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreGraphics
import Foundation

/// A 3 × 3 perspective transform with its last entry fixed at 1.
nonisolated struct Homography: Sendable {
    /// Row-major entries h0…h7; h8 is 1.
    private let h: [Double]

    /// Fits the transform that maps four source points exactly onto four target points.
    ///
    /// - Parameters:
    ///   - source: Four points, no three in a line.
    ///   - target: Where each source point must land.
    /// - Returns: `nil` if the points are degenerate.
    init?(from source: [CGPoint], to target: [CGPoint]) {
        guard source.count == 4, target.count == 4 else { return nil }
        var matrix = [[Double]](repeating: [Double](repeating: 0, count: 9), count: 8)
        for index in 0..<4 {
            let x = Double(source[index].x)
            let y = Double(source[index].y)
            let u = Double(target[index].x)
            let v = Double(target[index].y)
            matrix[2 * index] = [x, y, 1, 0, 0, 0, -u * x, -u * y, u]
            matrix[2 * index + 1] = [0, 0, 0, x, y, 1, -v * x, -v * y, v]
        }
        guard let solution = Self.solve(matrix) else { return nil }
        h = solution
    }

    /// Maps a point.
    ///
    /// - Parameter point: Point in the source plane.
    /// - Returns: The point in the target plane.
    func apply(_ point: CGPoint) -> CGPoint {
        let x = Double(point.x)
        let y = Double(point.y)
        let w = h[6] * x + h[7] * y + 1
        return CGPoint(x: (h[0] * x + h[1] * y + h[2]) / w,
                       y: (h[3] * x + h[4] * y + h[5]) / w)
    }

    /// Solves an 8 × 8 system given as rows of 8 coefficients and a right-hand side,
    /// by Gaussian elimination with partial pivoting.
    private static func solve(_ input: [[Double]]) -> [Double]? {
        var rows = input
        let size = 8
        for column in 0..<size {
            guard let pivot = (column..<size).max(by: { abs(rows[$0][column]) < abs(rows[$1][column]) }),
                  abs(rows[pivot][column]) > 1e-12 else { return nil }
            rows.swapAt(column, pivot)
            for row in (column + 1)..<size {
                let factor = rows[row][column] / rows[column][column]
                guard factor != 0 else { continue }
                for k in column...size {
                    rows[row][k] -= factor * rows[column][k]
                }
            }
        }
        var solution = [Double](repeating: 0, count: size)
        for row in stride(from: size - 1, through: 0, by: -1) {
            var sum = rows[row][size]
            for k in (row + 1)..<size {
                sum -= rows[row][k] * solution[k]
            }
            solution[row] = sum / rows[row][row]
        }
        return solution
    }
}
