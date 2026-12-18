//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExportImporter.swift
//  Ilex
//
//  Reads an Ilex export zip back in: to restore a backup, move trees to a new
//  phone, or gather colleagues' exports on one phone. Trees whose ID is already
//  on the phone are skipped whole, so importing the same zip twice, or a zip
//  that overlaps an earlier one, adds nothing twice.
//
//  Two formats:
//  - Field test (first build): trees.csv and leaves.csv with clean/miner/
//    caterpillar/holes/other columns. Leaves become one "unknown" branch with
//    holly v0 labels, exactly as the store migration does for the same data.
//  - Current: trees, branches, leaves and labels CSVs with photos/, cards/ and
//    leaves/ images. Exports made after 1.0.1 also have cards.csv (what processing
//    found on each card photo) and each leaf's card photo and outline, so those
//    come back too; older exports leave cards unprocessed and leaves unlinked.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

/// The files of an export, read and decompressed off the main actor.
nonisolated struct ExportContents: Sendable {
    /// Which build wrote the export.
    enum Format: Sendable {
        /// The first field-test build.
        case fieldTest
        /// Builds with branches and labels.
        case current
    }

    let format: Format
    let trees: CSVTable
    let branches: CSVTable?
    let leaves: CSVTable?
    let labels: CSVTable?
    /// Card photos and what processing found; `nil` in exports up to 1.0.1.
    let cards: CSVTable?
    /// Image files by path within the export folder, e.g. "photos/<name>.jpg".
    let files: [String: Data]

    /// Why an export couldn't be read.
    enum ReadError: LocalizedError {
        case noTrees

        var errorDescription: String? {
            String(localized: "That zip isn't an Ilex export: it has no trees.csv.")
        }
    }

    /// Reads an export zip.
    ///
    /// - Parameter data: The zip file.
    /// - Throws: `ZipArchive.ReadError` or `ReadError`.
    @concurrent
    static func read(_ data: Data) async throws -> ExportContents {
        try read(archive: ZipArchive(data: data))
    }

    /// Reads an export from an opened archive.
    static func read(archive: ZipArchive) throws -> ExportContents {
        // The export folder is wherever trees.csv is; Finder may add or drop a level.
        guard let treesPath = archive.paths.filter({ $0 == "trees.csv" || $0.hasSuffix("/trees.csv") })
            .min(by: { $0.count < $1.count }) else { throw ReadError.noTrees }
        let root = String(treesPath.dropLast("trees.csv".count))
        func table(_ name: String) throws -> CSVTable? {
            try archive.data(at: root + name).map { CSVTable(String(decoding: $0, as: UTF8.self)) }
        }
        guard let trees = try table("trees.csv") else { throw ReadError.noTrees }
        let leaves = try table("leaves.csv")
        let labels = try table("labels.csv")
        var files: [String: Data] = [:]
        for path in archive.paths where path.hasPrefix(root) && path.lowercased().hasSuffix(".jpg") {
            files[String(path.dropFirst(root.count))] = try archive.data(at: path)
        }
        let isFieldTest = labels == nil && (leaves?.header.contains("clean") ?? !trees.header.contains("protocol_id"))
        return ExportContents(format: isFieldTest ? .fieldTest : .current, trees: trees,
                              branches: try table("branches.csv"), leaves: leaves, labels: labels,
                              cards: try table("cards.csv"), files: files)
    }
}

/// What an import did.
nonisolated struct ImportSummary: Sendable, Equatable {
    var treesAdded = 0
    var treesSkipped = 0
    var branches = 0
    var leaves = 0
    var labels = 0
    var images = 0
    /// Images named in the CSVs but missing from the zip.
    var missingImages = 0
    var isFieldTest = false

    /// What to tell the collector, e.g. "Added 6 trees with 103 leaves and 4 images."
    var message: String {
        var parts: [String] = []
        if treesAdded == 0 {
            parts.append(String(localized: "No new trees."))
        } else {
            let added = AttributedString(localized: """
                Added ^[\(treesAdded) tree](inflect: true) with ^[\(leaves) leaf](inflect: true) \
                and ^[\(images) image](inflect: true).
                """)
            parts.append(String(added.characters))
        }
        if treesSkipped > 0 {
            let skipped = AttributedString(localized: "^[\(treesSkipped) tree](inflect: true) already on this phone")
            parts.append(String(localized: "\(String(skipped.characters)) left as they were."))
        }
        if missingImages > 0 {
            let missing = AttributedString(localized: "^[\(missingImages) image](inflect: true)")
            parts.append(String(localized: "\(String(missing.characters)) named in the export weren't in the zip."))
        }
        if isFieldTest, treesAdded > 0 {
            parts.append(String(localized: "Field-test leaves keep their original labels."))
        }
        return parts.joined(separator: " ")
    }
}

/// Adds an export's trees to a store.
enum ExportImporter {
    /// Inserts the trees not already in the store, with everything under them, and saves.
    ///
    /// - Parameters:
    ///   - contents: The export.
    ///   - context: The store.
    /// - Returns: What was added and skipped.
    static func apply(_ contents: ExportContents, to context: ModelContext) throws -> ImportSummary {
        let existing = Set(((try? context.fetch(FetchDescriptor<Tree>())) ?? []).map(\.id))
        var summary = ImportSummary(isFieldTest: contents.format == .fieldTest)
        let leavesByTree = Dictionary(grouping: contents.leaves?.rows ?? [], by: { $0["tree_id"] ?? "" })
        let branchesByTree = Dictionary(grouping: contents.branches?.rows ?? [], by: { $0["tree_id"] ?? "" })
        let leavesByBranch = Dictionary(grouping: contents.leaves?.rows ?? [], by: { $0["branch_id"] ?? "" })
        let labelsByLeaf = Dictionary(grouping: contents.labels?.rows ?? [], by: { $0["leaf_id"] ?? "" })
        let cardsByPhoto = Dictionary((contents.cards?.rows ?? []).map { ($0["card_photo_id"] ?? "", $0) },
                                      uniquingKeysWith: { first, _ in first })

        for row in contents.trees.rows {
            guard let id = Field.uuid(row["tree_id"]) else { continue }
            if existing.contains(id) {
                summary.treesSkipped += 1
                continue
            }
            let treeLeaves = leavesByTree[row["tree_id"] ?? ""] ?? []
            let tree = makeTree(row, id: id, format: contents.format, hasLeaves: !treeLeaves.isEmpty, in: context)
            summary.treesAdded += 1
            for name in Field.list(row["photo_files"]) {
                guard let data = contents.files["\(ExportBuilder.photosFolder)/\(name)"] else {
                    summary.missingImages += 1
                    continue
                }
                let photo = TreePhoto(id: Field.uuid(atEndOf: name) ?? UUID(), imageData: data, createdAt: tree.createdAt)
                context.insert(photo)
                photo.tree = tree
                summary.images += 1
            }
            switch contents.format {
            case .fieldTest:
                addFieldTestLeaves(treeLeaves, to: tree, summary: &summary, in: context)
            case .current:
                for branchRow in branchesByTree[row["tree_id"] ?? ""] ?? [] {
                    addBranch(branchRow, to: tree, leaves: leavesByBranch, labels: labelsByLeaf,
                              cards: cardsByPhoto, files: contents.files, summary: &summary, in: context)
                }
            }
        }
        try context.save()
        return summary
    }

    // MARK: - Trees

    private static func makeTree(_ row: [String: String], id: UUID, format: ExportContents.Format,
                                 hasLeaves: Bool, in context: ModelContext) -> Tree {
        let createdAt = Field.date(row["created_at"]) ?? .now
        let protocolID = Field.text(row["protocol_id"]) ?? ProtocolLibrary.currentID
        let protocolVersion: Int = switch format {
        case .fieldTest: hasLeaves ? ProtocolLibrary.legacyHollyVersion : ProtocolLibrary.currentVersion
        case .current: Field.int(row["protocol_version"]) ?? ProtocolLibrary.currentVersion
        }
        let tree = Tree(id: id, treeNumber: Field.int(row["tree_number"]) ?? 0,
                        collector: Field.text(row["collector"]), collectorID: Field.text(row["collector_id"]),
                        protocolID: protocolID, protocolVersion: protocolVersion, createdAt: createdAt)
        context.insert(tree)
        tree.sex = Field.text(row["sex"]).flatMap(TreeSex.init(rawValue:))
        tree.dbh = Field.double(row["dbh_cm"])
        if let latitude = Field.double(row["latitude"]), let longitude = Field.double(row["longitude"]) {
            tree.latitude = latitude
            tree.longitude = longitude
            tree.altitude = Field.double(row["altitude_m"])
            tree.horizontalAccuracy = Field.double(row["horizontal_accuracy_m"]) ?? 0
            tree.positionSpread = Field.double(row["position_spread_m"]) ?? 0
            tree.sampleCountGPS = max(Field.int(row["gps_readings"]) ?? 1, 1)
        }
        tree.leavesCollected = Field.int(row["leaves_collected"]) ?? 0
        tree.seedsCollected = Field.int(row["seeds_collected"]) ?? 0
        tree.notes = Field.text(row["notes"])
        tree.updatedAt = Field.date(row["updated_at"]) ?? createdAt
        tree.exportedOn = Field.date(row["exported_on"])
        return tree
    }

    // MARK: - Field-test leaves

    private static func addFieldTestLeaves(_ rows: [[String: String]], to tree: Tree,
                                           summary: inout ImportSummary, in context: ModelContext) {
        guard !rows.isEmpty else { return }
        let branch = Branch(unit: IlexMigrationPlan.unknownUnit, createdAt: tree.createdAt)
        context.insert(branch)
        branch.tree = tree
        summary.branches += 1
        for row in rows.sorted(by: { (Field.int($0["leaf_number"]) ?? 0) < (Field.int($1["leaf_number"]) ?? 0) }) {
            let leaf = Leaf(id: Field.uuid(row["leaf_id"]) ?? UUID(), position: Field.int(row["leaf_number"]) ?? 0,
                            createdAt: tree.createdAt)
            context.insert(leaf)
            leaf.notes = Field.text(row["notes"])
            leaf.branch = branch
            summary.leaves += 1
            let keys = IlexMigrationPlan.legacyLabelKeys(clean: Field.flag(row["clean"]),
                                                         miner: Field.flag(row["miner"]),
                                                         caterpillar: Field.flag(row["caterpillar"]),
                                                         holes: Field.flag(row["holes"]),
                                                         other: Field.flag(row["other"]))
            for key in keys {
                let label = LeafLabel(key: key, labeledBy: nil, createdAt: tree.createdAt)
                context.insert(label)
                label.leaf = leaf
                summary.labels += 1
            }
        }
    }

    // MARK: - Current format

    private static func addBranch(_ row: [String: String], to tree: Tree,
                                  leaves: [String: [[String: String]]], labels: [String: [[String: String]]],
                                  cards: [String: [String: String]], files: [String: Data],
                                  summary: inout ImportSummary, in context: ModelContext) {
        let branch = Branch(id: Field.uuid(row["branch_id"]) ?? UUID(), unit: Field.text(row["unit"]) ?? "",
                            createdAt: Field.date(row["created_at"]) ?? tree.createdAt)
        context.insert(branch)
        branch.compassHeading = Field.double(row["compass_heading"])
        branch.notes = Field.text(row["notes"])
        branch.tree = tree
        summary.branches += 1
        for name in Field.list(row["card_files"]) {
            guard let data = files["\(ExportBuilder.cardsFolder)/\(name)"] else {
                summary.missingImages += 1
                continue
            }
            let photo = BranchPhoto(id: Field.uuid(atEndOf: name) ?? UUID(), imageData: data,
                                    createdAt: branch.createdAt)
            context.insert(photo)
            photo.branch = branch
            if let card = cards[photo.id.uuidString] {
                restoreProcessing(card, to: photo)
            }
            summary.images += 1
        }
        for leafRow in leaves[row["branch_id"] ?? ""] ?? [] {
            let leaf = Leaf(id: Field.uuid(leafRow["leaf_id"]) ?? UUID(),
                            position: Field.int(leafRow["leaf_number"]) ?? 0,
                            createdAt: Field.date(leafRow["created_at"]) ?? branch.createdAt)
            context.insert(leaf)
            leaf.areaMM2 = Field.double(leafRow["area_mm2"])
            leaf.notes = Field.text(leafRow["notes"])
            leaf.photoID = Field.uuid(leafRow["card_photo_id"])
            leaf.outline = Field.text(leafRow["outline_mm"])
            if let name = Field.text(leafRow["image_file"]) {
                if let data = files["\(ExportBuilder.leavesFolder)/\(name)"] {
                    leaf.imageData = data
                    summary.images += 1
                } else {
                    summary.missingImages += 1
                }
            }
            leaf.branch = branch
            summary.leaves += 1
            for labelRow in labels[leafRow["leaf_id"] ?? ""] ?? [] {
                guard let key = Field.text(labelRow["key"]) else { continue }
                let label = LeafLabel(id: Field.uuid(labelRow["label_id"]) ?? UUID(), key: key,
                                      value: Field.double(labelRow["value"]) ?? 1,
                                      source: Field.text(labelRow["source"]) ?? LabelSource.manual.rawValue,
                                      labeledBy: Field.text(labelRow["labeled_by"]),
                                      createdAt: Field.date(labelRow["created_at"]) ?? leaf.createdAt)
                context.insert(label)
                label.points = Field.text(labelRow["points"])
                label.confidence = Field.double(labelRow["confidence"])
                label.modelVersion = Field.text(labelRow["model_version"])
                label.verifiedBy = Field.text(labelRow["verified_by"])
                label.verifiedAt = Field.date(labelRow["verified_at"])
                label.verdict = Field.text(labelRow["verdict"])
                label.leaf = leaf
                summary.labels += 1
            }
        }
    }

    /// Puts back what processing found on a card photo, from its `cards.csv` row.
    private static func restoreProcessing(_ row: [String: String], to photo: BranchPhoto) {
        photo.createdAt = Field.date(row["created_at"]) ?? photo.createdAt
        photo.processingNote = Field.text(row["processing_note"])
        guard let processedAt = Field.date(row["processed_at"]) else { return }
        photo.processedAt = processedAt
        photo.pixelsPerMM = Field.double(row["pixels_per_mm"]) ?? 0
        photo.markersFound = Field.int(row["markers_found"]) ?? 0
        photo.leavesFound = Field.int(row["leaves_found"]) ?? 0
    }
}

/// Field parsing for exported CSVs: empty means missing.
private nonisolated enum Field {
    static func text(_ value: String?) -> String? {
        guard let value, !value.isEmpty else { return nil }
        return value
    }

    static func int(_ value: String?) -> Int? {
        text(value).flatMap { Int($0) }
    }

    static func double(_ value: String?) -> Double? {
        text(value).flatMap { Double($0) }
    }

    static func flag(_ value: String?) -> Bool {
        value?.uppercased() == "TRUE"
    }

    static func uuid(_ value: String?) -> UUID? {
        text(value).flatMap { UUID(uuidString: $0) }
    }

    /// The last UUID in a file name like "<tree>_<photo>.jpg".
    static func uuid(atEndOf fileName: String) -> UUID? {
        let stem = fileName.split(separator: ".").first.map(String.init) ?? fileName
        return stem.split(separator: "_").last.flatMap { UUID(uuidString: String($0)) }
    }

    static func list(_ value: String?) -> [String] {
        (value ?? "").split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    static func date(_ value: String?) -> Date? {
        guard let text = text(value) else { return nil }
        return try? Date(text, strategy: .iso8601)
    }
}
