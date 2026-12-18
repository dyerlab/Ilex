//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MigrationTests.swift
//  IlexTests
//
//  Builds a real V1 store on disk, as the first field test left it, and opens it
//  with the V2 migration plan, the way the app will on the collectors' phones.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData
import Testing
@testable import Ilex

/// Tests that field-test data survives the move from SchemaV1 to SchemaV2.
@MainActor
struct MigrationTests {
    private let storeURL: URL = FileManager.default.temporaryDirectory
        .appending(path: "MigrationTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        .appending(path: "Ilex.store")

    private let scoredTreeID = UUID()
    private let emptyTreeID = UUID()
    private let firstLeafID = UUID()

    /// Writes two V1 trees: one with three scored leaves, one with none.
    private func writeV1Store() throws {
        try FileManager.default.createDirectory(at: storeURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: configuration)
        let context = container.mainContext

        let scored = SchemaV1.Tree(id: scoredTreeID, treeNumber: 7, collector: "RD")
        scored.sexCode = "female"
        scored.leavesCollected = 20
        scored.notes = "field test"
        context.insert(scored)
        let flags: [(UUID, Int, (SchemaV1.LeafScore) -> Void)] = [
            (firstLeafID, 1, { $0.isClean = true }),
            (UUID(), 2, { $0.hasMiner = true; $0.hasHoles = true }),
            (UUID(), 3, { $0.hasOther = true; $0.notes = "gall" }),
        ]
        for (id, position, apply) in flags {
            let leaf = SchemaV1.LeafScore(id: id, position: position)
            apply(leaf)
            context.insert(leaf)
            leaf.tree = scored
        }
        context.insert(SchemaV1.Tree(id: emptyTreeID, treeNumber: 8, collector: "RD"))
        try context.save()
    }

    private func openWithMigration() throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV2.self)
        let configuration = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, migrationPlan: IlexMigrationPlan.self, configurations: configuration)
    }

    private func tree(_ id: UUID, in container: ModelContainer) throws -> Tree {
        let trees = try container.mainContext.fetch(FetchDescriptor<Tree>())
        return try #require(trees.first { $0.id == id })
    }

    @Test func fieldTestLeavesBecomeLegacyLabelsOnAnUnknownBranch() throws {
        try writeV1Store()
        let container = try openWithMigration()
        let scored = try tree(scoredTreeID, in: container)

        #expect(scored.treeNumber == 7)
        #expect(scored.sexCode == "female")
        #expect(scored.leavesCollected == 20)
        #expect(scored.notes == "field test")
        #expect(scored.protocolID == "holly")
        #expect(scored.protocolVersion == ProtocolLibrary.legacyHollyVersion)

        let branch = try #require(scored.sortedBranches.first)
        #expect(scored.sortedBranches.count == 1)
        #expect(branch.unit == IlexMigrationPlan.unknownUnit)
        #expect(branch.sortedLeaves.map(\.position) == [1, 2, 3])
        #expect(branch.sortedLeaves.map(\.labelCode) == ["clean", "miner;holes", "other"])
        #expect(branch.sortedLeaves.first?.id == firstLeafID)
        #expect(branch.sortedLeaves.last?.notes == "gall")
    }

    @Test func treesWithoutLeavesMoveToTheCurrentProtocol() throws {
        try writeV1Store()
        let container = try openWithMigration()
        let empty = try tree(emptyTreeID, in: container)
        #expect(empty.protocolVersion == ProtocolLibrary.currentVersion)
        #expect(empty.sortedBranches.isEmpty)
    }

    @Test func legacyFlagsMapToProtocolV0Keys() {
        #expect(IlexMigrationPlan.legacyLabelKeys(clean: false, miner: true, caterpillar: true,
                                                  holes: false, other: true) == ["miner", "caterpillar", "other"])
        let legacy = ProtocolLibrary.find(id: "holly", version: 0)
        for key in ["clean", "miner", "caterpillar", "holes", "other"] {
            #expect(legacy?.label(key) != nil)
        }
    }
}
