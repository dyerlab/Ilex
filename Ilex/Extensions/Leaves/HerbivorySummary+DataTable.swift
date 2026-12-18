//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HerbivorySummary+DataTable.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZenCore

extension HerbivorySummary {
    /// The slices as a PresentationZen table: leaf counts on `y`, category titles on `x` and `label`,
    /// in category order.
    var dataTable: DataTable {
        DataTable(numbers: ["leaves": slices.map { Double($0.leaves) }],
                  strings: ["category": slices.map(\.category.title)],
                  roles: [.x: "category", .y: "leaves", .label: "category"])
    }

    /// The slices as one stacked bar named `name`: categories as segments, in category order.
    func barTable(named name: String = "") -> DataTable {
        DataTable(numbers: ["leaves": slices.map { Double($0.leaves) }],
                  strings: ["bar": Array(repeating: name, count: slices.count),
                            "category": slices.map(\.category.title)],
                  roles: [.x: "bar", .y: "leaves", .series: "category"])
    }
}
