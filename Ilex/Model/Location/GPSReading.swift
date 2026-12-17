//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  GPSReading.swift
//  Ilex
//
//  A plain value copy of CLLocation so the averaging maths can be tested without
//  Core Location and passed safely across concurrency domains.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreLocation
import Foundation

/// One GPS fix, reduced to the values the averaging uses.
nonisolated struct GPSReading: Sendable, Equatable {
    /// Latitude in decimal degrees (WGS84).
    let latitude: Double
    /// Longitude in decimal degrees (WGS84).
    let longitude: Double
    /// Altitude in metres, or `nil` when the fix had no valid vertical accuracy.
    let altitude: Double?
    /// Reported horizontal accuracy in metres; negative means the fix is invalid.
    let horizontalAccuracy: Double
    /// When the fix was taken.
    let timestamp: Date

    /// Creates a reading from raw values.
    ///
    /// - Parameters:
    ///   - latitude: Latitude in decimal degrees.
    ///   - longitude: Longitude in decimal degrees.
    ///   - altitude: Altitude in metres, if valid.
    ///   - horizontalAccuracy: Reported horizontal accuracy in metres.
    ///   - timestamp: When the fix was taken.
    init(latitude: Double,
         longitude: Double,
         altitude: Double? = nil,
         horizontalAccuracy: Double,
         timestamp: Date) {
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
        self.horizontalAccuracy = horizontalAccuracy
        self.timestamp = timestamp
    }

    /// Creates a reading from a Core Location fix.
    ///
    /// - Parameter location: The fix delivered by Core Location.
    init(_ location: CLLocation) {
        self.init(latitude: location.coordinate.latitude,
                  longitude: location.coordinate.longitude,
                  altitude: location.verticalAccuracy > 0 ? location.altitude : nil,
                  horizontalAccuracy: location.horizontalAccuracy,
                  timestamp: location.timestamp)
    }

    /// Whether this reading should go into an average.
    ///
    /// Rejects cached fixes from before the capture started, invalid fixes and fixes worse than the limit.
    ///
    /// - Parameters:
    ///   - start: When the capture started.
    ///   - maximumAccuracy: Worst acceptable horizontal accuracy, in metres.
    /// - Returns: `true` when the reading is usable.
    func isUsable(since start: Date, maximumAccuracy: Double) -> Bool {
        timestamp >= start && horizontalAccuracy >= 0 && horizontalAccuracy <= maximumAccuracy
    }
}
