//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExportError.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Failures while writing an export package.
nonisolated enum ExportError: Error, Equatable, LocalizedError {
    /// The zip could not be produced from the export folder.
    case zipFailed

    /// Message shown in the export alert.
    var errorDescription: String? {
        switch self {
        case .zipFailed: String(localized: "The export folder couldn't be zipped.")
        }
    }
}
