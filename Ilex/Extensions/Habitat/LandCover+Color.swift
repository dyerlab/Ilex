//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LandCover+Color.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

extension LandCoverClass {
    /// The class's standard NLCD legend colour.
    var color: Color {
        Color(red: Double(rgb >> 16 & 0xFF) / 255, green: Double(rgb >> 8 & 0xFF) / 255, blue: Double(rgb & 0xFF) / 255)
    }
}

extension TreeSex? {
    /// Display name, with "Unknown" for `nil`.
    var displayTitle: String {
        String(localized: MapMarkerStyle.key(for: self).title)
    }

    /// The sex's colour on charts and the map.
    var displayColor: Color {
        MapMarkerStyle.key(for: self).color
    }
}
