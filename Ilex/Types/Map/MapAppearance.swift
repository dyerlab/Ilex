//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MapAppearance.swift
//  Ilex
//
//  Satellite uses the hybrid style so road and place names stay visible over the
//  imagery, which helps when finding your way back to a tree.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import MapKit
import SwiftUI

/// The look of the home map.
enum MapAppearance: String, CaseIterable, Identifiable {
    /// Standard street map.
    case standard
    /// Satellite imagery with labels.
    case satellite

    /// Stable identity for SwiftUI.
    var id: String { rawValue }

    /// Display name.
    var title: LocalizedStringResource {
        switch self {
        case .standard: "Map"
        case .satellite: "Satellite"
        }
    }

    /// SF Symbol for this appearance.
    var systemImage: String {
        switch self {
        case .standard: "map"
        case .satellite: "globe.americas.fill"
        }
    }

    /// The other appearance, for a single toggle button.
    var toggled: MapAppearance {
        self == .standard ? .satellite : .standard
    }

    /// The MapKit style to draw with.
    var mapStyle: MapStyle {
        switch self {
        case .standard: .standard(elevation: .realistic)
        case .satellite: .hybrid(elevation: .realistic)
        }
    }
}
