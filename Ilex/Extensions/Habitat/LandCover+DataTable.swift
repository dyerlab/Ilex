//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LandCover+DataTable.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZenCore
import SwiftUI

extension LandCoverComposition {
    /// One stacked bar of this composition, classes from largest to smallest share.
    func barTable(named name: String = "") -> DataTable {
        let classes = classesByShare
        return DataTable(numbers: ["share": classes.map(\.fraction)],
                         strings: ["bar": Array(repeating: name, count: classes.count),
                                   "class": classes.map(\.landCover.name)],
                         roles: [.x: "bar", .y: "share", .series: "class"])
    }

    /// One stacked bar per named composition, in the order given, every class in NLCD order so a class sits in
    /// the same place on every bar.
    static func barsTable(_ bars: [(name: String, composition: LandCoverComposition)]) -> DataTable {
        let rows = bars.flatMap { bar in
            LandCoverClass.all.map { (bar.name, $0.name, bar.composition.fraction(of: $0.code)) }
        }
        return DataTable(numbers: ["share": rows.map(\.2)],
                         strings: ["bar": rows.map(\.0), "class": rows.map(\.1)],
                         roles: [.x: "bar", .y: "share", .series: "class"])
    }
}

extension LandCoverClass {
    /// Every class's MRLC colour, keyed by class name, for chart colour scales.
    static let colorsByName: [String: Color] = Dictionary(all.map { ($0.name, $0.color) },
                                                         uniquingKeysWith: { first, _ in first })
}
