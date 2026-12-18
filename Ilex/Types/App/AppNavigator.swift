//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  AppNavigator.swift
//  Ilex
//
//  The one place that says which tab is showing and what is pushed on each tab,
//  so views, App Intents (Siri, Shortcuts, Spotlight) and later deep links all
//  navigate the same way. Views get it from the environment; intents use
//  `AppNavigator.shared`, the same instance.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Observation
import SwiftData

/// Tab selection and navigation paths for the whole app.
@Observable
final class AppNavigator {
    /// The app-wide navigator.
    static let shared = AppNavigator()

    /// The tab on screen.
    var selectedTab = AppTab.trees
    /// Screens pushed on the Trees tab.
    var treesPath: [AppRoute] = []
    /// Screens pushed on the Map tab.
    var mapPath: [AppRoute] = []
    /// Screens pushed on the Settings tab.
    var settingsPath: [AppRoute] = []
    /// Screens pushed on the Search tab.
    var searchPath: [AppRoute] = []

    // MARK: - Navigation

    /// Shows a tree on the Trees tab, replacing whatever was pushed there.
    ///
    /// - Parameters:
    ///   - tree: The tree.
    ///   - capturesLocation: Starts GPS capture, as for a just-added tree.
    func show(_ tree: Tree, capturesLocation: Bool = false) {
        selectedTab = .trees
        treesPath = [.tree(tree, capturesLocation: capturesLocation)]
    }

    /// Shows the tree with an ID, if it exists.
    ///
    /// - Returns: Whether the tree was found.
    @discardableResult
    func showTree(id: UUID, in context: ModelContext) -> Bool {
        guard let tree = TreeStatistics.tree(id: id, in: context) else { return false }
        show(tree)
        return true
    }

    /// Switches to a tab at its root.
    func showRoot(of tab: AppTab) {
        selectedTab = tab
        switch tab {
        case .trees: treesPath = []
        case .map: mapPath = []
        case .settings: settingsPath = []
        case .search: searchPath = []
        }
    }

    /// Shows the Explore charts on the Trees tab.
    func showExplore() {
        selectedTab = .trees
        treesPath = [.explore]
    }

    // MARK: - Actions

    /// Adds a tree and opens it over the map, where trees are added.
    ///
    /// - Parameter context: Where to insert it.
    /// - Returns: The new tree.
    @discardableResult
    func addTree(in context: ModelContext) -> Tree {
        let tree = Tree.addNew(in: context)
        selectedTab = .map
        mapPath = [.tree(tree, capturesLocation: true)]
        return tree
    }
}
