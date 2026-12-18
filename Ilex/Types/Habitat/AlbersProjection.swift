//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AlbersProjection.swift
//  Ilex
//
//  NLCD's grid is CONUS Albers Equal Area (EPSG:5070: NAD83, standard parallels
//  29.5° and 45.5°, origin 23° N 96° W). Forward ellipsoidal formulas from Snyder
//  (1987), "Map Projections — A Working Manual", pp. 101–102. NAD83 and WGS84
//  differ by about a metre in the US, far below the 30 m cell, so GPS positions
//  go in as they are.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// CONUS Albers Equal Area (EPSG:5070), latitude/longitude to metres.
nonisolated enum AlbersProjection {
    private static let a = 6_378_137.0
    private static let flattening = 1 / 298.257222101
    private static let e2 = 2 * flattening - flattening * flattening
    private static let e = e2.squareRoot()
    private static let lat0 = 23.0 * .pi / 180
    private static let lat1 = 29.5 * .pi / 180
    private static let lat2 = 45.5 * .pi / 180
    private static let lon0 = -96.0 * .pi / 180

    private static func q(_ phi: Double) -> Double {
        let s = sin(phi)
        return (1 - e2) * (s / (1 - e2 * s * s) - 1 / (2 * e) * log((1 - e * s) / (1 + e * s)))
    }

    private static func m(_ phi: Double) -> Double {
        let s = sin(phi)
        return cos(phi) / (1 - e2 * s * s).squareRoot()
    }

    private static let n: Double = {
        let m1 = m(lat1), m2 = m(lat2)
        return (m1 * m1 - m2 * m2) / (q(lat2) - q(lat1))
    }()
    private static let c: Double = m(lat1) * m(lat1) + n * q(lat1)
    private static let rho0: Double = a * (c - n * q(lat0)).squareRoot() / n

    /// Projects a position.
    ///
    /// - Parameters:
    ///   - latitude: Degrees north.
    ///   - longitude: Degrees east.
    /// - Returns: Easting and northing in metres.
    static func project(latitude: Double, longitude: Double) -> (x: Double, y: Double) {
        let rho = a * (c - n * q(latitude * .pi / 180)).squareRoot() / n
        let theta = n * (longitude * .pi / 180 - lon0)
        return (rho * sin(theta), rho0 - rho * cos(theta))
    }
}
