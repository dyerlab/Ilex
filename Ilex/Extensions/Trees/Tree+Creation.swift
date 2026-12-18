//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Tree+Creation.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

extension Tree {
    /// Inserts a new tree with the next number and the collector from Settings, and saves.
    ///
    /// The save matters: a new model's identifier is temporary until the first save, and autosave
    /// swapping it mid-navigation changes the route's identity, which rebuilds the form and drops the
    /// GPS capture it just started. If the save fails, autosave retries.
    ///
    /// - Parameters:
    ///   - context: Where to insert it.
    ///   - defaults: Settings to read and advance.
    /// - Returns: The new tree.
    static func addNew(in context: ModelContext, defaults: UserDefaults = .standard) -> Tree {
        let existing = (try? context.fetch(FetchDescriptor<Tree>()))?.map(\.treeNumber) ?? []
        let next = TreeNumbering.next(stored: defaults.integer(forKey: SettingsKey.nextTreeNumber), existing: existing)
        defaults.set(next + 1, forKey: SettingsKey.nextTreeNumber)
        let collector = defaults.string(forKey: SettingsKey.collector) ?? ""
        let tree = Tree(treeNumber: next,
                        collector: collector.isEmpty ? nil : collector,
                        collectorID: CollectorIdentity.current(in: defaults))
        context.insert(tree)
        try? context.save()
        return tree
    }
}
