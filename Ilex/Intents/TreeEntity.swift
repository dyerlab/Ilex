//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeEntity.swift
//  Ilex
//
//  Trees as App Intents entities, so Siri, Shortcuts and Spotlight can name and
//  open them ("Open tree RD-12"). Values are copied out on the main actor, where
//  the SwiftData models live.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import AppIntents
import Foundation
import SwiftData

/// A tree as Siri and Shortcuts see it.
struct TreeEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tree"
    static let defaultQuery = TreeEntityQuery()

    let id: UUID
    /// Field label, e.g. "RD-12".
    @Property(title: "Label") var label: String
    /// "Female", "Male" or "Unknown".
    @Property(title: "Sex") var sex: String
    /// Leaves with at least one label.
    @Property(title: "Labelled Leaves") var labelledLeaves: Int
    /// When the tree was recorded.
    @Property(title: "Recorded") var recordedAt: Date

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "Tree \(label)",
                              subtitle: "\(sex) · \(labelledLeaves) labelled leaves",
                              image: .init(systemName: "tree"))
    }

    init(id: UUID, label: String, sex: String, labelledLeaves: Int, recordedAt: Date) {
        self.id = id
        self.label = label
        self.sex = sex
        self.labelledLeaves = labelledLeaves
        self.recordedAt = recordedAt
    }

    /// Copies a tree's values.
    @MainActor
    init(_ tree: Tree) {
        self.init(id: tree.id, label: tree.label, sex: tree.sex.displayTitle,
                  labelledLeaves: tree.labelledLeafCount, recordedAt: tree.createdAt)
    }
}

/// Finds trees by ID or by label text.
nonisolated struct TreeEntityQuery: EntityStringQuery {
    /// How many recent trees Shortcuts offers in pickers.
    private static let suggestionCount = 20

    func entities(for identifiers: [UUID]) async throws -> [TreeEntity] {
        await MainActor.run {
            let context = ModelContainerFactory.shared.mainContext
            return identifiers.compactMap { TreeStatistics.tree(id: $0, in: context).map(TreeEntity.init) }
        }
    }

    func entities(matching string: String) async throws -> [TreeEntity] {
        await MainActor.run {
            TreeStatistics.allTrees(in: ModelContainerFactory.shared.mainContext)
                .filter { $0.label.localizedStandardContains(string) || "\($0.treeNumber)" == string }
                .map(TreeEntity.init)
        }
    }

    func suggestedEntities() async throws -> [TreeEntity] {
        await MainActor.run {
            TreeStatistics.allTrees(in: ModelContainerFactory.shared.mainContext)
                .reversed()
                .prefix(Self.suggestionCount)
                .map(TreeEntity.init)
        }
    }
}

/// A tree sex as a Siri parameter ("How many female trees…").
nonisolated enum TreeSexOption: String, AppEnum {
    case female
    case male
    case unknown

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"
    static let caseDisplayRepresentations: [TreeSexOption: DisplayRepresentation] = [
        .female: DisplayRepresentation(title: "female", synonyms: ["fruiting", "berry"]),
        .male: DisplayRepresentation(title: "male", synonyms: ["pollen"]),
        .unknown: DisplayRepresentation(title: "unknown", synonyms: ["unsexed", "undetermined"]),
    ]

    /// The tree sex, `nil` for unknown.
    var sex: TreeSex? {
        switch self {
        case .female: .female
        case .male: .male
        case .unknown: nil
        }
    }
}
