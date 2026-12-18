//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeDatum+DataTable.swift
//  Ilex
//
//  Rows go female, male, unknown, because PresentationZen keeps groups and series in the order they first appear.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZenCore
import SwiftUI

extension TreeDatum {
    /// Sexes in the order charts show them.
    static let sexOrder: [TreeSex?] = [.female, .male, nil]

    /// Each sex's display colour, keyed by its display title.
    static let sexColors: [String: Color] = Dictionary(sexOrder.map { ($0.displayTitle, $0.displayColor) },
                                                       uniquingKeysWith: { first, _ in first })

    /// One row per tree with a value: its sex as `x` and the value as `y`, for a strip plot by sex.
    static func stripTable(_ data: [TreeDatum], value: (TreeDatum) -> Double?) -> DataTable {
        let rows = sortedBySex(data).compactMap { datum in value(datum).map { (datum.sex.displayTitle, $0) } }
        return DataTable(numbers: ["value": rows.map(\.1)],
                         strings: ["sex": rows.map(\.0)],
                         roles: [.x: "sex", .y: "value"])
    }

    /// One row per tree with both values: the gradient's share as `x`, herbivory as `y`, sex as `series`.
    static func scatterTable(_ data: [TreeDatum], gradient: HabitatGradient) -> DataTable {
        let rows = sortedBySex(data).compactMap { datum -> (Double, Double, String)? in
            guard let x = datum.share(of: gradient), let y = datum.herbivory else { return nil }
            return (x, y, datum.sex.displayTitle)
        }
        return DataTable(numbers: ["share": rows.map(\.0), "herbivory": rows.map(\.1)],
                         strings: ["sex": rows.map(\.2)],
                         roles: [.x: "share", .y: "herbivory", .series: "sex"])
    }

    private static func sortedBySex(_ data: [TreeDatum]) -> [TreeDatum] {
        data.sorted { (sexOrder.firstIndex(of: $0.sex) ?? 0) < (sexOrder.firstIndex(of: $1.sex) ?? 0) }
    }
}
