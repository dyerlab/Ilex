//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeSex.swift
//  Ilex
//
//  Holly is dioecious. Sex is optional on Tree because it can only be told from
//  flowers or fruit; nil means not yet determined.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Sex of a holly tree.
nonisolated enum TreeSex: String, CaseIterable, Identifiable, Sendable {
    /// Pollen-bearing tree.
    case male
    /// Fruit-bearing tree.
    case female

    /// Stable identity for SwiftUI lists.
    var id: String { rawValue }

    /// Display name.
    var title: LocalizedStringResource {
        switch self {
        case .male: "Male"
        case .female: "Female"
        }
    }
}
