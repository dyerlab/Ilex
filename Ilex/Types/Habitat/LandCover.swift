//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LandCover.swift
//  Ilex
//
//  NLCD classes with their legend names and the standard MRLC colours, the
//  coarse gradients the app plots against (forest, developed, agriculture,
//  wetland and water, open), and the composition of a circle around a tree.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// One NLCD land-cover class.
nonisolated struct LandCoverClass: Sendable, Identifiable, Hashable {
    /// NLCD code, e.g. 41.
    let code: Int
    /// Legend name.
    let name: String
    /// Standard MRLC legend colour, 0xRRGGBB.
    let rgb: Int

    var id: Int { code }

    /// The NLCD legend (CONUS and Alaska classes).
    static let all: [LandCoverClass] = [
        .init(code: 11, name: "Open water", rgb: 0x466B9F),
        .init(code: 12, name: "Perennial ice/snow", rgb: 0xD1DEF8),
        .init(code: 21, name: "Developed, open space", rgb: 0xDEC5C5),
        .init(code: 22, name: "Developed, low intensity", rgb: 0xD99282),
        .init(code: 23, name: "Developed, medium intensity", rgb: 0xEB0000),
        .init(code: 24, name: "Developed, high intensity", rgb: 0xAB0000),
        .init(code: 31, name: "Barren land", rgb: 0xB3AC9F),
        .init(code: 41, name: "Deciduous forest", rgb: 0x68AB5F),
        .init(code: 42, name: "Evergreen forest", rgb: 0x1C5F2C),
        .init(code: 43, name: "Mixed forest", rgb: 0xB5C58F),
        .init(code: 51, name: "Dwarf scrub", rgb: 0xAF963C),
        .init(code: 52, name: "Shrub/scrub", rgb: 0xCCB879),
        .init(code: 71, name: "Grassland/herbaceous", rgb: 0xDFDFC2),
        .init(code: 72, name: "Sedge/herbaceous", rgb: 0xD1D182),
        .init(code: 73, name: "Lichens", rgb: 0xA3CC51),
        .init(code: 74, name: "Moss", rgb: 0x82BA9E),
        .init(code: 81, name: "Pasture/hay", rgb: 0xDCD939),
        .init(code: 82, name: "Cultivated crops", rgb: 0xAB6C28),
        .init(code: 90, name: "Woody wetlands", rgb: 0xB8D9EB),
        .init(code: 95, name: "Emergent herbaceous wetlands", rgb: 0x6C9FB8),
    ]

    private static let byCode = Dictionary(uniqueKeysWithValues: all.map { ($0.code, $0) })

    /// The class with a code, or `nil` for no-data and unknown codes.
    static func with(code: Int) -> LandCoverClass? {
        byCode[code]
    }
}

/// A coarse land-cover gradient: the share of the circle in a group of classes.
nonisolated enum HabitatGradient: String, CaseIterable, Identifiable, Sendable {
    /// Deciduous, evergreen and mixed forest, and woody wetlands.
    case forest
    /// All four developed classes.
    case developed
    /// Pasture/hay and cultivated crops.
    case agriculture
    /// Shrub, grassland, barren and herbaceous classes.
    case open
    /// Open water and emergent wetlands.
    case water

    var id: String { rawValue }

    /// Axis title.
    var title: String {
        switch self {
        case .forest: String(localized: "Forest")
        case .developed: String(localized: "Developed")
        case .agriculture: String(localized: "Agriculture")
        case .open: String(localized: "Open")
        case .water: String(localized: "Water & wetland")
        }
    }

    /// NLCD codes in the group.
    var codes: Set<Int> {
        switch self {
        case .forest: [41, 42, 43, 90]
        case .developed: [21, 22, 23, 24]
        case .agriculture: [81, 82]
        case .open: [31, 51, 52, 71, 72, 73, 74]
        case .water: [11, 12, 95]
        }
    }
}

/// The land cover within a circle around a point.
nonisolated struct LandCoverComposition: Codable, Sendable, Equatable {
    /// Radius of the circle, in metres.
    let radius: Double
    /// NLCD product the cells came from, e.g. "NLCD 2021".
    let product: String
    /// Cells per NLCD code; no-data cells are left out.
    let cellCounts: [Int: Int]
    /// When it was fetched.
    let fetchedAt: Date

    /// Cells with a class.
    var totalCells: Int {
        cellCounts.values.reduce(0, +)
    }

    /// Share of the circle in one class, 0–1.
    func fraction(of code: Int) -> Double {
        totalCells == 0 ? 0 : Double(cellCounts[code] ?? 0) / Double(totalCells)
    }

    /// Share of the circle in a gradient's classes, 0–1.
    func fraction(of gradient: HabitatGradient) -> Double {
        guard totalCells > 0 else { return 0 }
        let inGroup = cellCounts.filter { gradient.codes.contains($0.key) }.values.reduce(0, +)
        return Double(inGroup) / Double(totalCells)
    }

    /// Classes present, largest first.
    var classesByShare: [(landCover: LandCoverClass, fraction: Double)] {
        cellCounts.keys
            .compactMap { LandCoverClass.with(code: $0) }
            .map { ($0, fraction(of: $0.code)) }
            .sorted { $0.fraction > $1.fraction }
    }

    /// Counts the classed cells of a raster whose centres fall inside a circle.
    ///
    /// - Parameters:
    ///   - raster: Cells of the grid around the point.
    ///   - originX: Easting of the raster's left edge.
    ///   - originY: Northing of the raster's top edge.
    ///   - cellSize: Cell size in metres.
    ///   - center: The point, in the raster's projection.
    ///   - radius: Circle radius in metres.
    ///   - product: Name of the data product.
    /// - Returns: The composition.
    static func within(_ raster: ByteTIFF, originX: Double, originY: Double, cellSize: Double,
                       center: (x: Double, y: Double), radius: Double, product: String,
                       fetchedAt: Date = .now) -> LandCoverComposition {
        var counts: [Int: Int] = [:]
        let radiusSquared = radius * radius
        for row in 0..<raster.height {
            let y = originY - (Double(row) + 0.5) * cellSize
            for column in 0..<raster.width {
                let x = originX + (Double(column) + 0.5) * cellSize
                let dx = x - center.x, dy = y - center.y
                guard dx * dx + dy * dy <= radiusSquared else { continue }
                let code = Int(raster[column, row])
                guard LandCoverClass.with(code: code) != nil else { continue }
                counts[code, default: 0] += 1
            }
        }
        return LandCoverComposition(radius: radius, product: product, cellCounts: counts, fetchedAt: fetchedAt)
    }
}
