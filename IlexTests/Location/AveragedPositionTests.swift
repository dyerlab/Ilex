//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AveragedPositionTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import Ilex

/// Tests for the GPS averaging maths and reading filters.
struct AveragedPositionTests {
    private let start = Date(timeIntervalSince1970: 1_000_000)
    private let maximumAccuracy = 20.0
    private let tolerance = 1e-6

    private func reading(_ latitude: Double,
                         _ longitude: Double,
                         accuracy: Double = 5,
                         altitude: Double? = nil,
                         secondsAfterStart: Double = 1) -> GPSReading {
        GPSReading(latitude: latitude,
                   longitude: longitude,
                   altitude: altitude,
                   horizontalAccuracy: accuracy,
                   timestamp: start.addingTimeInterval(secondsAfterStart))
    }

    private func average(_ readings: [GPSReading]) -> AveragedPosition? {
        AveragedPosition(readings: readings, since: start, maximumAccuracy: maximumAccuracy)
    }

    @Test func identicalReadingsAverageToThemselvesWithZeroSpread() throws {
        let readings = Array(repeating: reading(37.5, -77.4), count: 5)
        let position = try #require(average(readings))
        #expect(abs(position.latitude - 37.5) < tolerance)
        #expect(abs(position.longitude - -77.4) < tolerance)
        #expect(abs(position.spread) < tolerance)
        #expect(position.readingCount == 5)
        #expect(position.altitude == nil)
    }

    @Test func readingsTenMetresNorthAndSouthHaveTenMetreSpread() throws {
        let offset = 10 / AveragedPosition.metresPerDegree
        let readings = [reading(37.5 + offset, -77.4), reading(37.5 - offset, -77.4)]
        let position = try #require(average(readings))
        #expect(abs(position.latitude - 37.5) < tolerance)
        #expect(abs(position.spread - 10) < tolerance)
    }

    @Test func eastWestSpreadAllowsForLatitude() throws {
        let offset = 10 / (AveragedPosition.metresPerDegree * cos(60 * Double.pi / 180))
        let readings = [reading(60, 5 + offset), reading(60, 5 - offset)]
        let position = try #require(average(readings))
        #expect(abs(position.spread - 10) < tolerance)
    }

    @Test func cachedInvalidAndInaccurateReadingsAreIgnored() throws {
        let readings = [reading(1, 1, secondsAfterStart: -1),
                        reading(2, 2, accuracy: 25),
                        reading(3, 3, accuracy: -1),
                        reading(4, 4, accuracy: 20),
                        reading(6, 6, accuracy: 3)]
        let position = try #require(average(readings))
        #expect(position.readingCount == 2)
        #expect(abs(position.latitude - 5) < tolerance)
        #expect(abs(position.medianAccuracy - 11.5) < tolerance)
    }

    @Test func noUsableReadingsGivesNil() {
        #expect(average([]) == nil)
        #expect(average([reading(1, 1, accuracy: 50)]) == nil)
    }

    @Test func medianAccuracyAndAltitudeUseOnlyAvailableValues() throws {
        let readings = [reading(0, 0, accuracy: 9, altitude: 100),
                        reading(0, 0, accuracy: 2),
                        reading(0, 0, accuracy: 4, altitude: 110)]
        let position = try #require(average(readings))
        #expect(abs(position.medianAccuracy - 4) < tolerance)
        let altitude = try #require(position.altitude)
        #expect(abs(altitude - 105) < tolerance)
    }
}
