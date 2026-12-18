//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExportBuilder.swift
//  Ilex
//
//  Every CSV carries the tree's UUID in a column named tree_id, and every image
//  file name starts with it, so in R plain joins by "tree_id" (and "branch_id",
//  "leaf_id") work. A tree is always exported whole: if it changed, every branch,
//  leaf and label is written again with the same export_id as the tree row.
//  labels.csv is long (one row per label) so new protocols add rows, not columns.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Turns trees into the CSV text and image list of an export.
enum ExportBuilder {
    /// Columns of `trees.csv`.
    static let treeColumns = [
        "tree_id", "tree_label", "tree_number", "collector", "collector_id", "sex", "dbh_cm",
        "latitude", "longitude", "altitude_m", "horizontal_accuracy_m", "position_spread_m", "gps_readings",
        "leaves_collected", "seeds_collected", "branches_sampled", "leaves_labelled",
        "protocol_id", "protocol_version",
        "created_at", "updated_at", "exported_on", "export_id", "app_version", "notes", "photo_files",
    ]
    /// Columns of `branches.csv`.
    static let branchColumns = [
        "tree_id", "tree_label", "branch_id", "unit", "compass_heading", "leaves_labelled", "notes",
        "card_files", "created_at", "exported_on", "export_id",
    ]
    /// Columns of `leaves.csv`.
    static let leafColumns = [
        "tree_id", "tree_label", "branch_id", "unit", "leaf_id", "leaf_number", "labels",
        "area_mm2", "image_file", "notes", "created_at", "exported_on", "export_id",
        "card_photo_id", "outline_mm",
    ]
    /// Columns of `cards.csv`: one row per card photo, with what processing found.
    static let cardColumns = [
        "tree_id", "tree_label", "branch_id", "unit", "card_photo_id", "card_file", "pixels_per_mm",
        "markers_found", "leaves_found", "processed_at", "processing_note", "created_at",
        "exported_on", "export_id",
    ]
    /// Columns of `labels.csv`.
    static let labelColumns = [
        "tree_id", "branch_id", "leaf_id", "label_id", "protocol_id", "protocol_version",
        "key", "value", "points", "source", "confidence", "model_version", "labeled_by", "created_at",
        "verified_by", "verified_at", "verdict", "exported_on", "export_id",
    ]
    /// Folder of tree photos in the export.
    static let photosFolder = "photos"
    /// Folder of straightened card photos in the export.
    static let cardsFolder = "cards"
    /// Folder of leaf cut-outs in the export.
    static let leavesFolder = "leaves"
    /// Decimals for coordinates; 7 places is about 1 cm.
    private static let coordinateDecimals = 7
    /// Decimals for metre and centimetre measurements.
    private static let measurementDecimals = 1
    /// Decimals for model confidences.
    private static let confidenceDecimals = 3
    /// Decimals for card scale in pixels per millimetre.
    private static let scaleDecimals = 3

    /// Row-level values shared by every row of one export.
    private struct Stamp {
        let exportedOn: String
        let exportID: String
    }

    /// Builds the full contents of an export.
    ///
    /// - Parameters:
    ///   - trees: Trees to include.
    ///   - collector: Collector name for the folder name.
    ///   - date: Export timestamp.
    ///   - exportID: Identifier shared by every row of this export.
    ///   - appVersion: Version string written on every tree row.
    /// - Returns: The snapshot to write.
    static func snapshot(of trees: [Tree],
                         collector: String,
                         date: Date,
                         exportID: UUID,
                         appVersion: String) -> ExportSnapshot {
        let sorted = trees.sorted { $0.treeNumber < $1.treeNumber }
        let stamp = Stamp(exportedOn: CSVFormat.timestamp(date), exportID: exportID.uuidString)
        let treeRows = sorted.map { treeRow($0, stamp: stamp, appVersion: appVersion) }
        let branches = sorted.flatMap { tree in tree.sortedBranches.map { (tree, $0) } }
        let branchRows = branches.map { branchRow($1, of: $0, stamp: stamp) }
        let cardRows = branches.flatMap { tree, branch in
            branch.sortedPhotos.map { cardRow($0, on: branch, of: tree, stamp: stamp) }
        }
        let leaves = branches.flatMap { tree, branch in branch.sortedLeaves.map { (tree, branch, $0) } }
        let leafRows = leaves.map { leafRow($2, on: $1, of: $0, stamp: stamp) }
        let labelRows = leaves.flatMap { tree, branch, leaf in
            leaf.sortedLabels.map { labelRow($0, on: leaf, branch: branch, tree: tree, stamp: stamp) }
        }
        return ExportSnapshot(folderName: folderName(collector: collector, date: date),
                              treesCSV: CSVFormat.file(header: treeColumns, rows: treeRows),
                              branchesCSV: CSVFormat.file(header: branchColumns, rows: branchRows),
                              leavesCSV: CSVFormat.file(header: leafColumns, rows: leafRows),
                              labelsCSV: CSVFormat.file(header: labelColumns, rows: labelRows),
                              cardsCSV: CSVFormat.file(header: cardColumns, rows: cardRows),
                              photos: images(of: sorted))
    }

    /// Export folder name, `HollyExport_<collector>_<YYYY-MM-DD_HHMM>`, safe for any file system.
    ///
    /// - Parameters:
    ///   - collector: Collector name; characters other than letters, digits, `-` and `_` are dropped.
    ///   - date: Export timestamp, in the phone's time zone.
    /// - Returns: The folder name.
    static func folderName(collector: String, date: Date) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let cleaned = String(collector.unicodeScalars.filter { allowed.contains($0) && $0.isASCII })
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HHmm"
        return "HollyExport_\(cleaned.isEmpty ? "Unknown" : cleaned)_\(formatter.string(from: date))"
    }

    // MARK: - File names

    /// File name of a tree photo, `<treeUUID>_<photoUUID>.jpg`.
    ///
    /// - Parameters:
    ///   - photo: The photo.
    ///   - tree: Its tree.
    /// - Returns: The file name.
    static func photoFileName(_ photo: TreePhoto, of tree: Tree) -> String {
        "\(tree.id.uuidString)_\(photo.id.uuidString).jpg"
    }

    /// File name of a card photo, `<treeUUID>_<branchUUID>_<photoUUID>.jpg`.
    ///
    /// - Parameters:
    ///   - photo: The card photo.
    ///   - branch: Its branch.
    ///   - tree: The branch's tree.
    /// - Returns: The file name.
    static func cardFileName(_ photo: BranchPhoto, of branch: Branch, tree: Tree) -> String {
        "\(tree.id.uuidString)_\(branch.id.uuidString)_\(photo.id.uuidString).jpg"
    }

    /// File name of a leaf cut-out, `<treeUUID>_<branchUUID>_<leafUUID>.jpg`.
    ///
    /// - Parameters:
    ///   - leaf: The leaf.
    ///   - branch: Its branch.
    ///   - tree: The branch's tree.
    /// - Returns: The file name.
    static func leafFileName(_ leaf: Leaf, of branch: Branch, tree: Tree) -> String {
        "\(tree.id.uuidString)_\(branch.id.uuidString)_\(leaf.id.uuidString).jpg"
    }

    // MARK: - Rows

    private static func treeRow(_ tree: Tree, stamp: Stamp, appVersion: String) -> [String] {
        let photoFiles = tree.sortedPhotos.map { photoFileName($0, of: tree) }.joined(separator: ";")
        return [
            tree.id.uuidString, tree.label, String(tree.treeNumber), tree.collector ?? "", tree.collectorID ?? "",
            tree.sexCode ?? "",
            CSVFormat.number(tree.dbh, decimals: measurementDecimals),
            CSVFormat.number(tree.hasLocation ? tree.latitude : nil, decimals: coordinateDecimals),
            CSVFormat.number(tree.hasLocation ? tree.longitude : nil, decimals: coordinateDecimals),
            CSVFormat.number(tree.altitude, decimals: measurementDecimals),
            CSVFormat.number(tree.hasLocation ? tree.horizontalAccuracy : nil, decimals: measurementDecimals),
            CSVFormat.number(tree.hasLocation ? tree.positionSpread : nil, decimals: measurementDecimals),
            String(tree.sampleCountGPS),
            String(tree.leavesCollected), String(tree.seedsCollected),
            String(tree.sampledBranchCount), String(tree.labelledLeafCount),
            tree.protocolID, String(tree.protocolVersion),
            CSVFormat.timestamp(tree.createdAt), CSVFormat.timestamp(tree.updatedAt),
            stamp.exportedOn, stamp.exportID, appVersion, tree.notes ?? "", photoFiles,
        ]
    }

    private static func branchRow(_ branch: Branch, of tree: Tree, stamp: Stamp) -> [String] {
        let cardFiles = branch.sortedPhotos.map { cardFileName($0, of: branch, tree: tree) }.joined(separator: ";")
        return [
            tree.id.uuidString, tree.label, branch.id.uuidString, branch.unit,
            CSVFormat.number(branch.compassHeading, decimals: 0),
            String(branch.labelledLeafCount), branch.notes ?? "", cardFiles,
            CSVFormat.timestamp(branch.createdAt), stamp.exportedOn, stamp.exportID,
        ]
    }

    private static func leafRow(_ leaf: Leaf, on branch: Branch, of tree: Tree, stamp: Stamp) -> [String] {
        [
            tree.id.uuidString, tree.label, branch.id.uuidString, branch.unit,
            leaf.id.uuidString, String(leaf.position), leaf.labelCode,
            CSVFormat.number(leaf.areaMM2, decimals: measurementDecimals),
            leaf.imageData == nil ? "" : leafFileName(leaf, of: branch, tree: tree),
            leaf.notes ?? "", CSVFormat.timestamp(leaf.createdAt), stamp.exportedOn, stamp.exportID,
            leaf.photoID?.uuidString ?? "", leaf.outline ?? "",
        ]
    }

    private static func cardRow(_ photo: BranchPhoto, on branch: Branch, of tree: Tree, stamp: Stamp) -> [String] {
        [
            tree.id.uuidString, tree.label, branch.id.uuidString, branch.unit, photo.id.uuidString,
            photo.imageData == nil ? "" : cardFileName(photo, of: branch, tree: tree),
            photo.processedAt == nil ? "" : CSVFormat.number(photo.pixelsPerMM, decimals: scaleDecimals),
            photo.processedAt == nil ? "" : String(photo.markersFound),
            photo.processedAt == nil ? "" : String(photo.leavesFound),
            CSVFormat.timestamp(photo.processedAt), photo.processingNote ?? "",
            CSVFormat.timestamp(photo.createdAt), stamp.exportedOn, stamp.exportID,
        ]
    }

    private static func labelRow(_ label: LeafLabel,
                                 on leaf: Leaf,
                                 branch: Branch,
                                 tree: Tree,
                                 stamp: Stamp) -> [String] {
        [
            tree.id.uuidString, branch.id.uuidString, leaf.id.uuidString, label.id.uuidString,
            tree.protocolID, String(tree.protocolVersion),
            label.key, CSVFormat.number(label.value, decimals: 0), label.points ?? "", label.source,
            CSVFormat.number(label.confidence, decimals: confidenceDecimals), label.modelVersion ?? "",
            label.labeledBy ?? "", CSVFormat.timestamp(label.createdAt),
            label.verifiedBy ?? "", CSVFormat.timestamp(label.verifiedAt), label.verdict ?? "",
            stamp.exportedOn, stamp.exportID,
        ]
    }

    // MARK: - Images

    private static func images(of trees: [Tree]) -> [ExportPhoto] {
        trees.flatMap { tree in
            let treePhotos = tree.sortedPhotos.compactMap { photo in
                photo.imageData.map {
                    ExportPhoto(folder: photosFolder, fileName: photoFileName(photo, of: tree), data: $0)
                }
            }
            let branchImages = tree.sortedBranches.flatMap { branch in
                let cards = branch.sortedPhotos.compactMap { photo in
                    photo.imageData.map {
                        ExportPhoto(folder: cardsFolder, fileName: cardFileName(photo, of: branch, tree: tree), data: $0)
                    }
                }
                let leaves = branch.sortedLeaves.compactMap { leaf in
                    leaf.imageData.map {
                        ExportPhoto(folder: leavesFolder, fileName: leafFileName(leaf, of: branch, tree: tree), data: $0)
                    }
                }
                return cards + leaves
            }
            return treePhotos + branchImages
        }
    }
}
