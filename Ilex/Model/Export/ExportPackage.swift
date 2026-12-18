//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExportPackage.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

/// A written export waiting to be shared, and the trees to mark once it is.
struct ExportPackage: Identifiable {
    /// Identity for presenting the share sheet.
    let id = UUID()
    /// Location of the zip in the temporary directory.
    let zipURL: URL
    /// Timestamp written into the export and stamped on the trees.
    let exportDate: Date
    /// Trees included in the export.
    let treeIDs: [PersistentIdentifier]
}
