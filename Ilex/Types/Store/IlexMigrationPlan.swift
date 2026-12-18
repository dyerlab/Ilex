//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  IlexMigrationPlan.swift
//  Ilex
//
//  V1 → V2 replaces the tree's flat list of LeafScore rows with branches, leaves
//  and label rows. SwiftData can't map one entity onto three, so the stage reads
//  the old leaves before the store changes and rebuilds them afterwards. The field
//  test didn't record a direction, so they go on an "unknown" branch, and their
//  clean/miner/caterpillar/holes/other flags become labels of protocol holly v0,
//  which describes exactly those categories. Trees without leaves move straight
//  to the current protocol.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Synchronization
import SwiftData

/// Ordered schema versions and the migrations between them.
enum IlexMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self] }
    static var stages: [MigrationStage] { [migrateV1toV2] }

    /// Unit key given to leaves migrated from V1, which had no branch.
    static let unknownUnit = "unknown"

    /// Rebuilds V1 leaf scores as branches, leaves and protocol v0 labels.
    static let migrateV1toV2 = MigrationStage.custom(
        fromVersion: SchemaV1.self,
        toVersion: SchemaV2.self,
        willMigrate: { context in
            let leaves = try context.fetch(FetchDescriptor<SchemaV1.LeafScore>())
            let carried = leaves.compactMap { leaf -> LegacyLeaf? in
                guard let treeID = leaf.tree?.id else { return nil }
                return LegacyLeaf(treeID: treeID,
                                  leafID: leaf.id,
                                  position: leaf.position,
                                  notes: leaf.notes,
                                  createdAt: leaf.createdAt,
                                  labelKeys: legacyLabelKeys(clean: leaf.isClean,
                                                             miner: leaf.hasMiner,
                                                             caterpillar: leaf.hasCaterpillar,
                                                             holes: leaf.hasHoles,
                                                             other: leaf.hasOther))
            }
            pendingLeaves.withLock { $0 = carried }
        },
        didMigrate: { context in
            let carried = pendingLeaves.withLock { leaves in
                defer { leaves = [] }
                return leaves
            }
            let byTree = Dictionary(grouping: carried, by: \.treeID)
            let trees = try context.fetch(FetchDescriptor<SchemaV2.Tree>())
            for tree in trees {
                guard let leaves = byTree[tree.id], !leaves.isEmpty else {
                    tree.protocolID = ProtocolLibrary.currentID
                    tree.protocolVersion = ProtocolLibrary.currentVersion
                    continue
                }
                tree.protocolID = ProtocolLibrary.currentID
                tree.protocolVersion = ProtocolLibrary.legacyHollyVersion
                let branch = SchemaV2.Branch(unit: unknownUnit, createdAt: tree.createdAt)
                context.insert(branch)
                branch.tree = tree
                for old in leaves.sorted(by: { $0.position < $1.position }) {
                    let leaf = SchemaV2.Leaf(id: old.leafID, position: old.position, createdAt: old.createdAt)
                    leaf.notes = old.notes
                    context.insert(leaf)
                    leaf.branch = branch
                    for key in old.labelKeys {
                        let label = SchemaV2.LeafLabel(key: key,
                                                       labeledBy: nil,
                                                       createdAt: old.createdAt)
                        context.insert(label)
                        label.leaf = leaf
                    }
                }
            }
            try context.save()
        })

    /// Protocol v0 label keys for a V1 leaf's flags, in protocol order.
    ///
    /// - Parameters:
    ///   - clean: V1 `isClean`.
    ///   - miner: V1 `hasMiner`.
    ///   - caterpillar: V1 `hasCaterpillar`.
    ///   - holes: V1 `hasHoles`.
    ///   - other: V1 `hasOther`.
    /// - Returns: The keys of the flags that were set.
    nonisolated static func legacyLabelKeys(clean: Bool,
                                            miner: Bool,
                                            caterpillar: Bool,
                                            holes: Bool,
                                            other: Bool) -> [String] {
        [("clean", clean), ("miner", miner), ("caterpillar", caterpillar), ("holes", holes), ("other", other)]
            .filter(\.1)
            .map(\.0)
    }

    /// A V1 leaf held in memory while the store changes shape.
    private struct LegacyLeaf: Sendable {
        let treeID: UUID
        let leafID: UUID
        let position: Int
        let notes: String?
        let createdAt: Date
        let labelKeys: [String]
    }

    /// Leaves read by `willMigrate`, waiting for `didMigrate`.
    private static let pendingLeaves = Mutex<[LegacyLeaf]>([])
}
