//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SchemaV2.swift
//  Ilex
//
//  Version 2 adds the protocol-based sampling model: Tree → Branch → Leaf →
//  LeafLabel, card photos on branches, the collector ID and the protocol a tree
//  was sampled under. Labels are rows with a protocol key, not fixed Bool fields,
//  so a new species or label set needs no schema change.
//
//  Same rules as V1 so a sync service stays possible: no unique constraints, every
//  stored property optional or defaulted, every relationship optional with an
//  inverse.
//
//  V2 may be edited in place only until a build carrying it is installed on any
//  device (TestFlight included): a store written by one shape of V2 can't be opened
//  by another ("unknown model version") and the app stops at launch. From the first
//  TestFlight build on, changes go in a SchemaV3 with a migration stage.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

/// Version 2 of the Ilex data model.
enum SchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] {
        [Tree.self, TreePhoto.self, Branch.self, BranchPhoto.self, Leaf.self, LeafLabel.self]
    }

    /// One sampled plant: position, plant data, photo and sampled branches.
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
        /// Root-mean-square distance of the readings from their mean, in metres.
        var positionSpread: Double = 0
        /// Number of GPS readings in the average; `0` means no position captured yet.
        var sampleCountGPS: Int = 0

        // MARK: - Tree data

        /// ``TreeSex`` raw value, or `nil` when not determined.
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
        /// Set on every user edit anywhere in the tree (branches, leaves, labels), and never by export.
        var updatedAt: Date = Date()
        /// When the tree was last included in an export; `nil` means never exported.
        var exportedOn: Date?
        /// Collector's name or initials, stamped from Settings when the tree is created.
        var collector: String?
        /// Collector's ID (a UUID string), stamped from Settings when the tree is created.
        var collectorID: String?
        /// Family of the ``SamplingProtocol`` the tree was sampled under.
        var protocolID: String = "holly"
        /// Version of that protocol; `0` marks trees from the first field test.
        var protocolVersion: Int = 1

        // MARK: - Children

        /// Photos of this tree; deleted with it.
        @Relationship(deleteRule: .cascade, inverse: \TreePhoto.tree)
        var photos: [TreePhoto]? = []
        /// Sampled branches (one per protocol unit at most); deleted with the tree.
        @Relationship(deleteRule: .cascade, inverse: \Branch.tree)
        var branches: [Branch]? = []

        /// Creates a tree with no position or data yet.
        ///
        /// - Parameters:
        ///   - id: Merge key; a new UUID by default.
        ///   - treeNumber: Number from the per-collector counter.
        ///   - collector: Collector's name or initials.
        ///   - collectorID: Collector's ID.
        ///   - protocolID: Protocol family the tree is sampled under.
        ///   - protocolVersion: Protocol version the tree is sampled under.
        ///   - createdAt: Creation time, also used as the first `updatedAt`.
        init(id: UUID = UUID(),
             treeNumber: Int,
             collector: String? = nil,
             collectorID: String? = nil,
             protocolID: String = ProtocolLibrary.currentID,
             protocolVersion: Int = ProtocolLibrary.currentVersion,
             createdAt: Date = .now) {
            self.id = id
            self.treeNumber = treeNumber
            self.collector = collector
            self.collectorID = collectorID
            self.protocolID = protocolID
            self.protocolVersion = protocolVersion
            self.createdAt = createdAt
            self.updatedAt = createdAt
        }
    }

    /// One photo of a tree, stored as a downscaled JPEG.
    @Model
    final class TreePhoto {
        /// Identifier, also used in the exported file name.
        var id: UUID = UUID()
        /// JPEG bytes, kept outside the database file.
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

    /// One sampling unit on a tree, such as the north branch, with its card photos and leaves.
    @Model
    final class Branch {
        /// Identifier for the branch in exports.
        var id: UUID = UUID()
        /// Protocol unit key, e.g. `N`.
        var unit: String = ""
        /// Compass heading in degrees when the card photo was taken; `nil` when not measured.
        var compassHeading: Double?
        /// Free-text notes about the branch.
        var notes: String?
        /// When the branch was first recorded.
        var createdAt: Date = Date()
        /// The tree this branch is on.
        var tree: Tree?
        /// Card photos of this branch's leaves; deleted with it.
        @Relationship(deleteRule: .cascade, inverse: \BranchPhoto.branch)
        var photos: [BranchPhoto]? = []
        /// Leaves from this branch; deleted with it.
        @Relationship(deleteRule: .cascade, inverse: \Leaf.branch)
        var leaves: [Leaf]? = []

        /// Creates a branch for a protocol unit.
        ///
        /// - Parameters:
        ///   - id: Identifier; a new UUID by default.
        ///   - unit: Protocol unit key.
        ///   - createdAt: When the branch was first recorded.
        init(id: UUID = UUID(),
             unit: String,
             createdAt: Date = .now) {
            self.id = id
            self.unit = unit
            self.createdAt = createdAt
        }
    }

    /// A photo of a branch's leaves on the card, as the camera took it.
    ///
    /// Once its leaves are cut out the photo itself may be purged (``imageData`` set to `nil`);
    /// the record stays so leaves still point at the photo they came from.
    @Model
    final class BranchPhoto {
        /// Identifier, also used in exported file names and on leaves cut from it.
        var id: UUID = UUID()
        /// JPEG bytes of the original photo, kept outside the database file; `nil` once purged.
        @Attribute(.externalStorage)
        var imageData: Data?
        /// Pixels per millimetre of the straightened card the leaves were cut from; `0` if not processed.
        var pixelsPerMM: Double = 0
        /// How many of the card's corner markers were found.
        var markersFound: Int = 0
        /// How many leaves were cut out of the photo.
        var leavesFound: Int = 0
        /// When the photo was processed; `nil` if it hasn't been.
        var processedAt: Date?
        /// Short outcome of processing, e.g. why it failed.
        var processingNote: String?
        /// When the photo was taken.
        var createdAt: Date = Date()
        /// The branch this photo belongs to.
        var branch: Branch?

        /// Creates a card photo.
        ///
        /// - Parameters:
        ///   - id: Identifier; a new UUID by default.
        ///   - imageData: JPEG bytes, or `nil` to keep only the record.
        ///   - pixelsPerMM: Scale of the straightened card, or `0`.
        ///   - createdAt: When the photo was taken.
        init(id: UUID = UUID(),
             imageData: Data?,
             pixelsPerMM: Double = 0,
             createdAt: Date = .now) {
            self.id = id
            self.imageData = imageData
            self.pixelsPerMM = pixelsPerMM
            self.createdAt = createdAt
        }
    }

    /// One leaf from a branch: its image when it was cut from a card photo, and its labels.
    @Model
    final class Leaf {
        /// Identifier for the leaf in exports and file names.
        var id: UUID = UUID()
        /// 1-based position within the branch.
        var position: Int = 0
        /// Free-text notes about this leaf.
        var notes: String?
        /// When the leaf was recorded.
        var createdAt: Date = Date()
        /// JPEG cut-out of the leaf from the straightened card; `nil` for leaves labelled without a photo.
        @Attribute(.externalStorage)
        var imageData: Data?
        /// The ``BranchPhoto`` the leaf was cut from.
        var photoID: UUID?
        /// JSON polygon of the leaf outline, in card millimetres.
        var outline: String?
        /// Leaf area in square millimetres.
        var areaMM2: Double?
        /// The branch this leaf came from.
        var branch: Branch?
        /// Labels on this leaf; deleted with it.
        @Relationship(deleteRule: .cascade, inverse: \LeafLabel.leaf)
        var labels: [LeafLabel]? = []

        /// Creates an unlabelled leaf.
        ///
        /// - Parameters:
        ///   - id: Identifier; a new UUID by default.
        ///   - position: 1-based position within the branch.
        ///   - createdAt: When the leaf was recorded.
        init(id: UUID = UUID(),
             position: Int,
             createdAt: Date = .now) {
            self.id = id
            self.position = position
            self.createdAt = createdAt
        }
    }

    /// One label on a leaf; a label that is off has no row.
    @Model
    final class LeafLabel {
        /// Identifier for the label row in exports.
        var id: UUID = UUID()
        /// Protocol label key, e.g. `mine`.
        var key: String = ""
        /// `1` for presence labels; the count for count labels.
        var value: Double = 1
        /// JSON tap positions on the leaf image (0–1 coordinates), e.g. one per counted mine.
        var points: String?
        /// ``LabelSource`` raw value: who or what set the label.
        var source: String = "manual"
        /// Model confidence for a suggested label.
        var confidence: Double?
        /// Model or method that suggested the label.
        var modelVersion: String?
        /// Collector ID of the person who set the label.
        var labeledBy: String?
        /// When the label was set or last changed.
        var createdAt: Date = Date()
        /// Collector ID of the person who verified the label.
        var verifiedBy: String?
        /// When the label was verified.
        var verifiedAt: Date?
        /// ``LabelVerdict`` raw value from verification.
        var verdict: String?
        /// The leaf this label is on.
        var leaf: Leaf?

        /// Creates a label.
        ///
        /// - Parameters:
        ///   - id: Identifier; a new UUID by default.
        ///   - key: Protocol label key.
        ///   - value: `1` for presence, or the count.
        ///   - source: Who or what set it.
        ///   - labeledBy: Collector ID of the labeller.
        ///   - createdAt: When it was set.
        init(id: UUID = UUID(),
             key: String,
             value: Double = 1,
             source: String = "manual",
             labeledBy: String? = nil,
             createdAt: Date = .now) {
            self.id = id
            self.key = key
            self.value = value
            self.source = source
            self.labeledBy = labeledBy
            self.createdAt = createdAt
        }
    }
}
