//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Branch+Leaves.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

extension Branch {
    /// The protocol of the branch's tree.
    var samplingProtocol: SamplingProtocol {
        tree?.samplingProtocol ?? ProtocolLibrary.current
    }

    /// Display name of the branch's unit, e.g. "North".
    var unitTitle: String {
        samplingProtocol.unit(unit)?.title ?? unit
    }

    /// Leaves in scoring order.
    var sortedLeaves: [Leaf] {
        (leaves ?? []).sorted { $0.position < $1.position }
    }

    /// The first leaf after a position that has no label yet.
    ///
    /// - Parameter position: Position to search after; `0` searches from the start.
    /// - Returns: The leaf, or `nil` when every later leaf is labelled.
    func nextUnlabelledLeaf(after position: Int) -> Leaf? {
        sortedLeaves.first { $0.position > position && !$0.isLabelled }
    }

    /// Number of leaves with at least one label.
    var labelledLeafCount: Int {
        (leaves ?? []).filter(\.isLabelled).count
    }

    /// True when nothing has been recorded on the branch: no leaves, photos, notes or heading.
    var isEmpty: Bool {
        (leaves ?? []).isEmpty && (photos ?? []).isEmpty && notes == nil && compassHeading == nil
    }

    /// Records a user edit on the branch's tree.
    func touch() {
        tree?.touch()
    }

    /// Adds an unlabelled leaf at the end of the sequence.
    ///
    /// - Parameter context: Context the new leaf is inserted into.
    /// - Returns: The new leaf.
    @discardableResult
    func addLeaf(in context: ModelContext) -> Leaf {
        let nextPosition = (leaves ?? []).map(\.position).max().map { $0 + 1 } ?? 1
        let leaf = Leaf(position: nextPosition)
        context.insert(leaf)
        leaf.branch = self
        touch()
        return leaf
    }

    /// Deletes a leaf and renumbers the rest so positions stay 1…n with no gaps.
    ///
    /// - Parameters:
    ///   - leaf: Leaf to delete.
    ///   - context: Context that owns the leaf.
    func removeLeaf(_ leaf: Leaf, in context: ModelContext) {
        leaves?.removeAll { $0.persistentModelID == leaf.persistentModelID }
        context.delete(leaf)
        for (index, remaining) in sortedLeaves.enumerated() {
            remaining.position = index + 1
        }
        touch()
    }

    /// Sets the notes, storing `nil` for empty text.
    ///
    /// - Parameter text: New notes.
    func setNotes(_ text: String) {
        let newValue = text.isEmpty ? nil : text
        guard notes != newValue else { return }
        notes = newValue
        touch()
    }
}
