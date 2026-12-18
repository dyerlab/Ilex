//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExportSnapshot.swift
//  Ilex
//
//  A Sendable copy of everything an export writes, taken on the main actor so the
//  file writing and zipping can happen off it without touching SwiftData models.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The finished contents of one export, ready to write to disk.
nonisolated struct ExportSnapshot: Sendable {
    /// Name of the export folder and of the zip, without extension.
    let folderName: String
    /// Contents of `trees.csv`.
    let treesCSV: String
    /// Contents of `branches.csv`.
    let branchesCSV: String
    /// Contents of `leaves.csv`.
    let leavesCSV: String
    /// Contents of `labels.csv`.
    let labelsCSV: String
    /// Contents of `cards.csv`.
    let cardsCSV: String
    /// Images for the `photos/`, `cards/` and `leaves/` folders.
    let photos: [ExportPhoto]
}
