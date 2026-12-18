//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HerbivorySummary.swift
//  Ilex
//
//  Labels on a leaf aren't exclusive (a leaf can have mines and chewing), so a pie
//  of label counts wouldn't add up to anything. Instead each labelled leaf gets one
//  category: "Can't tell" wins; otherwise its single damage label, or "Multiple
//  damage" for two or more; otherwise "No herbivory" if marked so; otherwise "Not
//  herbivory" when only look-alikes were labelled. The categories come from the
//  protocol's label groups, so other species and the field-test labels work too.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The one category a labelled leaf falls into for summaries.
nonisolated struct HerbivoryCategory: Hashable, Sendable, Identifiable {
    /// Key used for colours and identity: a damage label's key, or one of the fixed keys.
    let key: String
    /// Display name.
    let title: String
    /// What kind of category it is.
    let role: LabelRole
    /// Position of a damage label in the protocol, for its colour; `nil` for the fixed categories.
    let damageIndex: Int?

    /// Stable identity for SwiftUI.
    var id: String { key }

    /// What summaries group by: single damage types by title, so labels with the same name in different
    /// protocols (holly v0's `miner` and v2's `mine`, both "Miner") are one category; other categories by key.
    var groupingKey: String {
        role == .damage && damageIndex != nil ? "damage:" + title.lowercased() : key
    }

    /// This category with another colour slot.
    func withDamageIndex(_ index: Int) -> HerbivoryCategory {
        HerbivoryCategory(key: key, title: title, role: role, damageIndex: index)
    }

    /// Key of the "two or more damage types" category.
    static let multipleKey = "multiple"
    /// Key of the "no herbivory" category.
    static let clearKey = "clear"
    /// Key of the "look-alikes only" category.
    static let lookalikeKey = "lookalike"
    /// Key of the "can't tell" category.
    static let unsureKey = "unsure"
}

/// Herbivory across a set of leaves: one category per labelled leaf, plus totals.
nonisolated struct HerbivorySummary: Sendable {
    /// One slice of the summary.
    struct Slice: Sendable, Identifiable {
        let category: HerbivoryCategory
        let leaves: Int

        var id: String { category.key }
    }

    /// Categories with at least one leaf, in display order.
    let slices: [Slice]
    /// Leaves with at least one label.
    let labelledLeaves: Int
    /// Leaves without labels.
    let unlabelledLeaves: Int
    /// Labelled leaves with at least one damage label.
    let damagedLeaves: Int
    /// Totals of count labels, e.g. ("Leaf mine", 9), in protocol order.
    let countTotals: [(title: String, total: Int)]

    /// Share of labelled leaves with herbivory, 0–1; `nil` with no labelled leaves.
    var damagedFraction: Double? {
        labelledLeaves == 0 ? nil : Double(damagedLeaves) / Double(labelledLeaves)
    }

    /// Summarises leaves, each read against its own tree's protocol.
    ///
    /// - Parameter leaves: Leaves of one branch, one tree or many trees.
    @MainActor
    init(leaves: [Leaf]) {
        let entries = leaves.map { leaf in
            (protocol: leaf.samplingProtocol,
             labels: leaf.sortedLabels.map { (key: $0.key, value: Int($0.value)) })
        }
        self.init(entries: entries)
    }

    /// Summarises leaves given as label lists.
    ///
    /// - Parameter entries: For each leaf, its protocol and its labels' keys and values.
    init(entries: [(protocol: SamplingProtocol, labels: [(key: String, value: Int)])]) {
        var counts: [String: Int] = [:]
        var categories: [String: HerbivoryCategory] = [:]
        var order: [String: Int] = [:]
        var countTotals: [String: (title: String, total: Int, order: Int)] = [:]
        var labelled = 0
        var damaged = 0
        for entry in entries {
            guard let category = Self.category(of: entry.labels.map(\.key), in: entry.protocol) else { continue }
            labelled += 1
            if category.role == .damage { damaged += 1 }
            let group = category.groupingKey
            counts[group, default: 0] += 1
            // The same damage type can sit at different places in different protocols; keep the earliest.
            if categories[group].map({ ($0.damageIndex ?? 0) > (category.damageIndex ?? 0) }) ?? true {
                categories[group] = category
            }
            order[group] = Self.sortOrder(of: categories[group] ?? category)
            for label in entry.labels {
                guard let spec = entry.protocol.label(label.key), spec.kind == .count,
                      let index = entry.protocol.labels.firstIndex(of: spec) else { continue }
                let current = countTotals[spec.title]?.total ?? 0
                countTotals[spec.title] = (spec.title, current + label.value, index)
            }
        }
        let sorted = counts.keys
            .sorted { (order[$0] ?? 0, $0) < (order[$1] ?? 0, $1) }
            .compactMap { key in categories[key].map { Slice(category: $0, leaves: counts[key] ?? 0) } }
        slices = Self.separatingColors(sorted)
        labelledLeaves = labelled
        unlabelledLeaves = entries.count - labelled
        damagedLeaves = damaged
        self.countTotals = countTotals.values.sorted { $0.order < $1.order }.map { ($0.title, $0.total) }
    }

    /// The category of a leaf with these labels, or `nil` if it has none.
    ///
    /// - Parameters:
    ///   - keys: The leaf's label keys.
    ///   - samplingProtocol: The protocol the labels belong to.
    /// - Returns: The category.
    static func category(of keys: [String], in samplingProtocol: SamplingProtocol) -> HerbivoryCategory? {
        guard !keys.isEmpty else { return nil }
        func role(_ key: String) -> LabelRole? {
            guard let group = samplingProtocol.label(key)?.group else { return nil }
            return samplingProtocol.labelGroups.first { $0.key == group }?.role
        }
        let roles = keys.compactMap(role)
        if roles.contains(.unsure) {
            return HerbivoryCategory(key: HerbivoryCategory.unsureKey, title: String(localized: "Can't tell"),
                                     role: .unsure, damageIndex: nil)
        }
        let damage = samplingProtocol.labels.filter { keys.contains($0.key) && role($0.key) == .damage }
        if damage.count > 1 {
            return HerbivoryCategory(key: HerbivoryCategory.multipleKey, title: String(localized: "Multiple damage"),
                                     role: .damage, damageIndex: nil)
        }
        if let only = damage.first {
            let index = samplingProtocol.labels.filter { role($0.key) == .damage }.firstIndex(of: only)
            return HerbivoryCategory(key: only.key, title: only.title, role: .damage, damageIndex: index)
        }
        if roles.contains(.clear) {
            return HerbivoryCategory(key: HerbivoryCategory.clearKey, title: String(localized: "No herbivory"),
                                     role: .clear, damageIndex: nil)
        }
        if roles.contains(.lookalike) {
            return HerbivoryCategory(key: HerbivoryCategory.lookalikeKey, title: String(localized: "Not herbivory"),
                                     role: .lookalike, damageIndex: nil)
        }
        return nil
    }

    /// Gives each damage type its own colour slot. Within one protocol they already differ; across protocols two
    /// types can share a position (holly v0's "Caterpillar" and v2's "Miner out" are both second), so later ones
    /// move to the next free slot.
    private static func separatingColors(_ slices: [Slice]) -> [Slice] {
        var used = Set<Int>()
        return slices.map { slice in
            guard let index = slice.category.damageIndex else { return slice }
            var free = index
            while used.contains(free) { free += 1 }
            used.insert(free)
            return free == index ? slice : Slice(category: slice.category.withDamageIndex(free), leaves: slice.leaves)
        }
    }

    /// No herbivory first, then single damage types in protocol order, multiple, look-alikes, can't tell.
    private static func sortOrder(of category: HerbivoryCategory) -> Int {
        switch category.role {
        case .clear: 0
        case .damage: category.key == HerbivoryCategory.multipleKey ? 900 : 100 + (category.damageIndex ?? 0)
        case .lookalike: 950
        case .unsure: 990
        }
    }
}
