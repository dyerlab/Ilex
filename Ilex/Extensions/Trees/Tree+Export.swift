//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Tree+Export.swift
//  Ilex
//
//  Export state is kept apart from updatedAt so that exporting never looks like
//  an edit to sync or to the R deduplication rule.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

extension Tree {
    /// True when the tree has never been exported or was edited after its last export.
    var needsExport: Bool {
        guard let exportedOn else { return true }
        return updatedAt > exportedOn
    }

    /// Records that this tree was included in an export, leaving ``updatedAt`` alone.
    ///
    /// - Parameter date: Timestamp of the export.
    func markExported(at date: Date) {
        exportedOn = date
    }
}
