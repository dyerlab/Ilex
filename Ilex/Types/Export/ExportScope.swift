//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExportScope.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Which trees an export includes.
enum ExportScope: String, CaseIterable, Identifiable {
    /// Trees never exported, or edited since their last export.
    case changed
    /// Every tree.
    case all

    /// Stable identity for SwiftUI.
    var id: String { rawValue }

    /// Display name.
    var title: LocalizedStringResource {
        switch self {
        case .changed: "Changed"
        case .all: "All Trees"
        }
    }
}
