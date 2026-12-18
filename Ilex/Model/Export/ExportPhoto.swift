//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExportPhoto.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// One image to write into a folder of the export.
nonisolated struct ExportPhoto: Sendable {
    /// Subfolder of the export: `photos`, `cards` or `leaves`.
    let folder: String
    /// File name, starting with the tree's UUID.
    let fileName: String
    /// JPEG bytes.
    let data: Data
}
