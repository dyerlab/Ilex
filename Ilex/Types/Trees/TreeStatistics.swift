//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeStatistics.swift
//  Ilex
//
//  Questions about the trees on this phone, answered from a model context.
//  App Intents (Siri, Shortcuts) use these so their answers match the screens.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

/// Counts and lookups over the stored trees.
enum TreeStatistics {
    /// All trees, oldest first.
    static func allTrees(in context: ModelContext) -> [Tree] {
        (try? context.fetch(FetchDescriptor<Tree>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
    }

    /// Number of trees, optionally of one sex.
    ///
    /// - Parameters:
    ///   - sex: Only trees of this sex; `.some(nil)` counts trees of unknown sex; `nil` counts all.
    ///   - context: The store.
    static func count(sex: TreeSex?? = nil, in context: ModelContext) -> Int {
        let trees = allTrees(in: context)
        guard let sex else { return trees.count }
        return trees.filter { $0.sex == sex }.count
    }

    /// The most recently recorded tree.
    static func lastSampled(in context: ModelContext) -> Tree? {
        var descriptor = FetchDescriptor<Tree>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }

    /// The tree with an ID.
    static func tree(id: UUID, in context: ModelContext) -> Tree? {
        var descriptor = FetchDescriptor<Tree>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }

    /// Herbivory across all trees, then for each sex with labelled leaves, as a sentence.
    ///
    /// - Returns: e.g. "Of 120 labelled leaves on 14 trees, 38% have herbivory. Females 42%, males 31%."
    static func herbivorySentence(in context: ModelContext) -> String {
        let trees = allTrees(in: context)
        let overall = HerbivorySummary(leaves: trees.flatMap(\.allLeaves))
        guard let fraction = overall.damagedFraction else {
            return String(localized: "No leaves have been labelled yet.")
        }
        let labelledTrees = trees.filter { $0.labelledLeafCount > 0 }.count
        var sentence = String(localized: """
            Of \(overall.labelledLeaves) labelled leaves on \(labelledTrees) trees, \
            \(percent(fraction)) have herbivory.
            """)
        let bySex: [String] = [TreeSex.female, .male].compactMap { sex in
            let summary = HerbivorySummary(leaves: trees.filter { $0.sex == sex }.flatMap(\.allLeaves))
            guard let share = summary.damagedFraction else { return nil }
            return sex == .female ? String(localized: "females \(percent(share))")
                                  : String(localized: "males \(percent(share))")
        }
        if !bySex.isEmpty {
            let list = bySex.joined(separator: ", ")
            sentence += " " + list.prefix(1).uppercased() + list.dropFirst() + "."
        }
        return sentence
    }

    private static func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(0)))
    }
}
