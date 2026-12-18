//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AppRoute.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Screens pushed onto the root navigation stack above the map.
enum AppRoute: Hashable {
    /// The searchable list of all trees.
    case treeList
    /// The editor for one tree; `capturesLocation` starts background GPS capture, as for a just-added tree.
    case tree(Tree, capturesLocation: Bool = false)
    /// The export screen.
    case export
    /// The settings screen.
    case settings
    /// Charts of herbivory, sex and land cover.
    case explore
}
