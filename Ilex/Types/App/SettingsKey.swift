//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SettingsKey.swift
//  Ilex
//
//  One place for UserDefaults keys so the Settings screen (step 7), tree creation
//  and export can't drift apart.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Keys for values stored with `@AppStorage`.
nonisolated enum SettingsKey {
    /// Collector's name or initials, stamped on new trees and used in export folder names.
    static let collector = "collector"
    /// Collector's ID, a UUID string created on first launch and stamped on new trees and labels.
    static let collectorID = "collectorID"
    /// Whether a card photo is kept after its leaves are cut out (`false` keeps only the leaves).
    static let keepCardPhotos = "keepCardPhotos"
    /// Number of usable GPS readings a capture collects before saving.
    static let targetReadings = "targetReadings"
    /// Number the next new tree gets; `0` means not set yet, so numbering continues from the highest tree.
    static let nextTreeNumber = "nextTreeNumber"
    /// Whether land cover is looked up around trees (sends their positions to USGS).
    static let landCoverEnabled = "landCoverEnabled"
    /// Radius of the land-cover circle, in metres.
    static let landCoverRadius = "landCoverRadius"
    /// Raw value of the home map's `MapMarkerStyle`.
    static let mapMarkers = "mapMarkers"
    /// Raw value of the home map's `MapAppearance`.
    static let mapAppearance = "mapAppearance"
    /// Time of the last completed export, as seconds since 1970; `0` means never.
    static let lastExportDate = "lastExportDate"
    /// Whether the welcome screen has been finished on this phone.
    static let hasFinishedWelcome = "hasFinishedWelcome"
}
