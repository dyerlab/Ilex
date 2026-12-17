//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Tree+Leaves.swift
//  Ilex
//
//  Leaf changes touch the parent tree because the tree's updatedAt is what export
//  and the R deduplication rule use to pick the newest version of a tree.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

extension Tree {
    /// Leaves in scoring order.
    var sortedLeaves: [LeafScore] {
        (leaves ?? []).sorted { $0.position < $1.position }
    }

    /// Number of leaves with a score (clean or at least one damage type).
    var scoredLeafCount: Int {
        (leaves ?? []).filter(\.isScored).count
    }

    /// Number of leaves scored clean.
    var cleanLeafCount: Int {
        (leaves ?? []).filter(\.isClean).count
    }

    /// Adds an unscored leaf at the end of the sequence.
    ///
    /// - Parameter context: Context the new leaf is inserted into.
    /// - Returns: The new leaf.
    @discardableResult
    func addLeaf(in context: ModelContext) -> LeafScore {
        let nextPosition = (leaves ?? []).map(\.position).max().map { $0 + 1 } ?? 1
        let leaf = LeafScore(position: nextPosition)
        context.insert(leaf)
        leaf.tree = self
        touch()
        return leaf
    }

    /// Deletes a leaf and renumbers the rest so positions stay 1…n with no gaps.
    ///
    /// - Parameters:
    ///   - leaf: Leaf to delete.
    ///   - context: Context that owns the leaf.
    func removeLeaf(_ leaf: LeafScore, in context: ModelContext) {
        leaves?.removeAll { $0.persistentModelID == leaf.persistentModelID }
        context.delete(leaf)
        for (index, remaining) in sortedLeaves.enumerated() {
            remaining.position = index + 1
        }
        touch()
    }
}
