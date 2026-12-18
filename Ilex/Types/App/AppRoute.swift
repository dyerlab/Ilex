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

/// The app's tabs, in tab-bar order.
enum AppTab: String, Hashable, CaseIterable {
    /// The tree list and the study summary.
    case trees
    /// The map of located trees.
    case map
    /// Settings, with export.
    case settings
    /// Search across trees; shown as the trailing search tab.
    case search
}

/// Screens pushed onto a tab's navigation stack.
enum AppRoute: Hashable {
    /// The editor for one tree; `capturesLocation` starts background GPS capture, as for a just-added tree.
    case tree(Tree, capturesLocation: Bool = false)
    /// The export screen.
    case export
    /// Charts of herbivory, sex and land cover.
    case explore
}
