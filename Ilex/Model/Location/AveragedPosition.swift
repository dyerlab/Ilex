//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AveragedPosition.swift
//  Ilex
//
//  A simple mean of latitude and longitude is fine at this scale: over a few metres
//  the curvature error is far below GPS noise. Consecutive fixes are correlated,
//  so the spread is a description of the readings, not a confidence interval.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The averaged position of a set of GPS readings, with figures describing its quality.
nonisolated struct AveragedPosition: Sendable, Equatable {
    /// Metres per degree of latitude, using the mean Earth radius; accurate to well under 1% at any latitude.
    static let metresPerDegree = 111_320.0

    /// Mean latitude in decimal degrees (WGS84).
    let latitude: Double
    /// Mean longitude in decimal degrees (WGS84).
    let longitude: Double
    /// Mean altitude in metres, or `nil` when no reading had a valid altitude.
    let altitude: Double?
    /// Median reported horizontal accuracy of the readings used, in metres.
    let medianAccuracy: Double
    /// Root-mean-square distance of the readings from their mean, in metres.
    let spread: Double
    /// Number of readings in the average.
    let readingCount: Int

    /// Averages the usable readings.
    ///
    /// The spread is the root-mean-square horizontal distance from the mean,
    /// `sqrt(mean(dNorth² + dEast²))`, with offsets converted to metres on a local flat approximation.
    ///
    /// - Parameters:
    ///   - readings: Every reading received during the capture.
    ///   - start: When the capture started; earlier (cached) readings are ignored.
    ///   - maximumAccuracy: Worst acceptable horizontal accuracy, in metres.
    /// - Returns: The average, or `nil` if no reading passed the filters.
    init?(readings: [GPSReading], since start: Date, maximumAccuracy: Double) {
        let usable = readings.filter { $0.isUsable(since: start, maximumAccuracy: maximumAccuracy) }
        guard !usable.isEmpty else { return nil }
        let count = Double(usable.count)

        let meanLatitude = usable.map(\.latitude).reduce(0, +) / count
        let meanLongitude = usable.map(\.longitude).reduce(0, +) / count

        let altitudes = usable.compactMap(\.altitude)
        let meanAltitude = altitudes.isEmpty ? nil : altitudes.reduce(0, +) / Double(altitudes.count)

        let metresPerDegreeLongitude = Self.metresPerDegree * cos(meanLatitude * .pi / 180)
        let squaredDistances = usable.map { reading in
            let north = (reading.latitude - meanLatitude) * Self.metresPerDegree
            let east = (reading.longitude - meanLongitude) * metresPerDegreeLongitude
            return north * north + east * east
        }

        latitude = meanLatitude
        longitude = meanLongitude
        altitude = meanAltitude
        medianAccuracy = Self.median(of: usable.map(\.horizontalAccuracy))
        spread = (squaredDistances.reduce(0, +) / count).squareRoot()
        readingCount = usable.count
    }

    /// Median of a non-empty array.
    private static func median(of values: [Double]) -> Double {
        let sorted = values.sorted()
        let middle = sorted.count / 2
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }
}
