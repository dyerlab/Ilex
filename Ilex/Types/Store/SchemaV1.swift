//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SchemaV1.swift
//  Ilex
//
//  The models live inside a VersionedSchema from day one so later changes can
//  be written as migrations. The store syncs with CloudKit, so once the CloudKit
//  schema is deployed every change must be additive: add fields, never rename or
//  remove them. CloudKit also forbids unique constraints, and needs every stored
//  property optional or defaulted and every relationship optional with an inverse.
//  V1 is frozen: it is the shape of the first field test's stores, which
//  IlexMigrationPlan moves to SchemaV2. Never edit it.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

/// Version 1 of the Ilex data model.
enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [Tree.self, TreePhoto.self, LeafScore.self]
    }

    /// One sampled holly tree: position, sex, lab collections, notes, photos and leaf scores.
    @Model
    final class Tree {
        /// Merge key across devices, exports and collectors. Unique by convention, not by constraint.
        var id: UUID = UUID()
        /// Human-friendly number from the per-collector counter.
        var treeNumber: Int = 0

        // MARK: - Location (WGS84)

        /// Mean latitude of the filtered GPS readings, in decimal degrees.
        var latitude: Double = 0
        /// Mean longitude of the filtered GPS readings, in decimal degrees.
        var longitude: Double = 0
        /// Mean altitude in metres, or `nil` when no reading had a valid vertical accuracy.
        var altitude: Double?
        /// Median of the reported horizontal accuracies of the readings used, in metres.
        var horizontalAccuracy: Double = 0
        /// Standard deviation of the readings around their mean, in metres.
        var positionSpread: Double = 0
        /// Number of GPS readings in the average; `0` means no position captured yet.
        var sampleCountGPS: Int = 0

        // MARK: - Tree data

        /// ``TreeSex`` raw value, or `nil` when not determined.
        ///
        /// A plain string so CloudKit and the CSV see a simple value.
        var sexCode: String?
        /// Diameter at breast height (1.37 m), in centimetres; `nil` when not measured.
        var dbh: Double?
        /// Number of leaves collected for processing in the lab.
        var leavesCollected: Int = 0
        /// Number of seeds collected for processing in the lab.
        var seedsCollected: Int = 0
        /// Free-text notes about the tree.
        var notes: String?

        // MARK: - Bookkeeping

        /// When the tree was first recorded.
        var createdAt: Date = Date()
        /// Set on every user edit, including leaf scores, and never by export.
        var updatedAt: Date = Date()
        /// When the tree was last included in an export; `nil` means never exported.
        var exportedOn: Date?
        /// Collector's name or initials, stamped from Settings when the tree is created.
        var collector: String?

        // MARK: - Children

        /// Photos of this tree; deleted with it.
        @Relationship(deleteRule: .cascade, inverse: \TreePhoto.tree)
        var photos: [TreePhoto]? = []
        /// Leaves scored on this tree; deleted with it.
        @Relationship(deleteRule: .cascade, inverse: \LeafScore.tree)
        var leaves: [LeafScore]? = []

        /// Creates a tree with no position or data yet.
        ///
        /// - Parameters:
        ///   - id: Merge key; a new UUID by default.
        ///   - treeNumber: Number from the per-collector counter.
        ///   - collector: Collector's name or initials.
        ///   - createdAt: Creation time, also used as the first `updatedAt`.
        init(id: UUID = UUID(),
             treeNumber: Int,
             collector: String? = nil,
             createdAt: Date = .now) {
            self.id = id
            self.treeNumber = treeNumber
            self.collector = collector
            self.createdAt = createdAt
            self.updatedAt = createdAt
        }
    }

    /// One photo of a tree, stored as a downscaled JPEG.
    @Model
    final class TreePhoto {
        /// Identifier, also used in the exported file name.
        var id: UUID = UUID()
        /// JPEG bytes, kept outside the database file and synced as a CloudKit asset.
        @Attribute(.externalStorage)
        var imageData: Data?
        /// When the photo was added; orders a tree's photos.
        var createdAt: Date = Date()
        /// The tree this photo belongs to.
        var tree: Tree?

        /// Creates a photo from JPEG data.
        ///
        /// - Parameters:
        ///   - id: Identifier; a new UUID by default.
        ///   - imageData: Downscaled JPEG bytes.
        ///   - createdAt: When the photo was added.
        init(id: UUID = UUID(),
             imageData: Data,
             createdAt: Date = .now) {
            self.id = id
            self.imageData = imageData
            self.createdAt = createdAt
        }
    }

    /// The damage score for one leaf in a tree's scoring sequence.
    ///
    /// `isClean` is exclusive of the four damage flags; the damage flags are not exclusive of each other.
    @Model
    final class LeafScore {
        /// Identifier for the leaf row in exports.
        var id: UUID = UUID()
        /// 1-based position in the tree's scoring sequence.
        var position: Int = 0
        /// No herbivory of any kind.
        var isClean: Bool = false
        /// Leaf-miner damage.
        var hasMiner: Bool = false
        /// Caterpillar feeding damage.
        var hasCaterpillar: Bool = false
        /// Holes through the leaf.
        var hasHoles: Bool = false
        /// Any other herbivory; describe it in ``notes``.
        var hasOther: Bool = false
        /// Free-text notes about this leaf.
        var notes: String?
        /// When the leaf was scored.
        var createdAt: Date = Date()
        /// The tree this leaf came from.
        var tree: Tree?

        /// Creates an unscored leaf.
        ///
        /// - Parameters:
        ///   - id: Identifier; a new UUID by default.
        ///   - position: 1-based position in the tree's sequence.
        ///   - createdAt: When the leaf was scored.
        init(id: UUID = UUID(),
             position: Int,
             createdAt: Date = .now) {
            self.id = id
            self.position = position
            self.createdAt = createdAt
        }
    }
}
