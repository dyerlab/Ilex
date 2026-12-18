//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Tree+Branches.swift
//  Ilex
//
//  A branch record is created the first time something is recorded for a unit,
//  so directions that weren't sampled never show up in exports.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

extension Tree {
    /// The protocol this tree was sampled under.
    var samplingProtocol: SamplingProtocol {
        ProtocolLibrary.resolve(id: protocolID, version: protocolVersion)
    }

    /// Branches in protocol unit order; units the protocol doesn't know come last.
    var sortedBranches: [Branch] {
        let order = samplingProtocol.units.map(\.key)
        return (branches ?? []).sorted { first, second in
            let firstIndex = order.firstIndex(of: first.unit) ?? order.count
            let secondIndex = order.firstIndex(of: second.unit) ?? order.count
            return (firstIndex, first.createdAt) < (secondIndex, second.createdAt)
        }
    }

    /// Every leaf on the tree, branch by branch in scoring order.
    var allLeaves: [Leaf] {
        sortedBranches.flatMap(\.sortedLeaves)
    }

    /// Number of leaves with at least one label.
    var labelledLeafCount: Int {
        allLeaves.filter(\.isLabelled).count
    }

    /// Number of branches with at least one leaf.
    var sampledBranchCount: Int {
        (branches ?? []).filter { !($0.leaves ?? []).isEmpty }.count
    }

    /// The units to show on the form: the protocol's, plus any recorded unit it doesn't list.
    var displayedUnits: [SamplingUnitSpec] {
        let units = samplingProtocol.units
        let known = Set(units.map(\.key))
        let extra = sortedBranches
            .map(\.unit)
            .filter { !known.contains($0) }
            .map { SamplingUnitSpec(key: $0, title: $0) }
        return units + extra
    }

    /// The branch recorded for a unit, if any.
    ///
    /// - Parameter unit: Protocol unit key.
    /// - Returns: The branch, or `nil` when nothing was recorded for that unit.
    func branch(for unit: String) -> Branch? {
        sortedBranches.first { $0.unit == unit }
    }

    /// The branch for a unit, created if it doesn't exist yet.
    ///
    /// - Parameters:
    ///   - unit: Protocol unit key.
    ///   - context: Context a new branch is inserted into.
    /// - Returns: The existing or new branch.
    @discardableResult
    func branch(for unit: String, in context: ModelContext) -> Branch {
        if let existing = branch(for: unit) {
            return existing
        }
        let branch = Branch(unit: unit)
        context.insert(branch)
        branch.tree = self
        touch()
        return branch
    }

    /// Deletes a branch that has no leaves, photos or notes, so unsampled units stay out of exports.
    ///
    /// - Parameters:
    ///   - branch: Branch to check.
    ///   - context: Context that owns it.
    func removeBranchIfEmpty(_ branch: Branch, in context: ModelContext) {
        guard branch.isEmpty else { return }
        removeBranch(branch, in: context)
    }

    /// Deletes a branch with its photos, leaves and labels.
    ///
    /// - Parameters:
    ///   - branch: Branch to delete.
    ///   - context: Context that owns it.
    func removeBranch(_ branch: Branch, in context: ModelContext) {
        branches?.removeAll { $0.persistentModelID == branch.persistentModelID }
        context.delete(branch)
        touch()
    }
}
