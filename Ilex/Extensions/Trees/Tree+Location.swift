//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Tree+Location.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreLocation
import Foundation

extension Tree {
    /// True once a position has been captured.
    var hasLocation: Bool {
        sampleCountGPS > 0
    }

    /// The captured position as a map coordinate.
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// Stores an averaged position on the tree and records the edit.
    ///
    /// - Parameter position: The averaged GPS position.
    func apply(_ position: AveragedPosition) {
        latitude = position.latitude
        longitude = position.longitude
        altitude = position.altitude
        horizontalAccuracy = position.medianAccuracy
        positionSpread = position.spread
        sampleCountGPS = position.readingCount
        touch()
    }
}
