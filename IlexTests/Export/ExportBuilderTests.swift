//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExportBuilderTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData
import Testing
@testable import Ilex

/// Tests that exports carry the right rows and share the tree UUID across files.
@MainActor
struct ExportBuilderTests {
    private let container = ModelContainerFactory.makePreview()
    private let exportID = UUID()
    private let date = Date(timeIntervalSince1970: 1_800_000_000)

    private var trees: [Tree] {
        (try? container.mainContext.fetch(FetchDescriptor<Tree>())) ?? []
    }

    private func snapshot() -> ExportSnapshot {
        ExportBuilder.snapshot(of: trees, collector: "R D/1", date: date, exportID: exportID, appVersion: "1.0 (1)")
    }

    /// Splits a file into records of fields; good enough for these tests' unquoted fields.
    private func records(_ file: String) -> [[String]] {
        file.dropFirst()
            .components(separatedBy: CSVFormat.lineEnding)
            .filter { !$0.isEmpty }
            .map { $0.components(separatedBy: ",") }
    }

    @Test func treeFileHasAHeaderAndOneRowPerTree() {
        let rows = records(snapshot().treesCSV)
        #expect(rows.first == ExportBuilder.treeColumns)
        #expect(rows.count == trees.count + 1)
    }

    @Test func leafRowsUseTheirTreesUUIDAsTreeID() throws {
        let snapshot = snapshot()
        let treeRows = records(snapshot.treesCSV).dropFirst()
        let leafRows = records(snapshot.leavesCSV).dropFirst()
        let treeIDs = Set(treeRows.map { $0[0] })
        #expect(ExportBuilder.leafColumns.first == "tree_id")
        #expect(ExportBuilder.treeColumns.first == "tree_id")
        #expect(leafRows.count == trees.map(\.allLeaves.count).reduce(0, +))
        #expect(leafRows.allSatisfy { treeIDs.contains($0[0]) })
        for tree in trees {
            let rowsForTree = leafRows.filter { $0[0] == tree.id.uuidString }
            #expect(rowsForTree.count == tree.allLeaves.count)
        }
    }

    @Test func branchFileHasOneRowPerRecordedBranch() {
        let rows = records(snapshot().branchesCSV)
        #expect(rows.first == ExportBuilder.branchColumns)
        #expect(rows.count == trees.map { $0.sortedBranches.count }.reduce(0, +) + 1)
        let unitIndex = ExportBuilder.branchColumns.firstIndex(of: "unit") ?? 0
        #expect(Set(rows.dropFirst().map { $0[unitIndex] }) == ["N", "E", "S"])
    }

    @Test func labelFileIsLongWithOneRowPerLabel() {
        let snapshot = snapshot()
        let rows = records(snapshot.labelsCSV)
        let labelCount = trees.flatMap(\.allLeaves).map { $0.labels?.count ?? 0 }.reduce(0, +)
        #expect(rows.first == ExportBuilder.labelColumns)
        #expect(rows.count == labelCount + 1)
        let keyIndex = ExportBuilder.labelColumns.firstIndex(of: "key") ?? 0
        let valueIndex = ExportBuilder.labelColumns.firstIndex(of: "value") ?? 0
        let byIndex = ExportBuilder.labelColumns.firstIndex(of: "labeled_by") ?? 0
        let mineCounts = rows.dropFirst().filter { $0[keyIndex] == "mine" }.map { $0[valueIndex] }
        #expect(mineCounts.sorted() == ["1", "2"])
        #expect(rows.dropFirst().allSatisfy { $0[byIndex] == Tree.sampleCollectorID })
    }

    @Test func leafAndLabelRowsLinkToTheirBranches() {
        let snapshot = snapshot()
        let branchIDs = Set(records(snapshot.branchesCSV).dropFirst().map { $0[2] })
        let leafRows = records(snapshot.leavesCSV).dropFirst()
        let leafIDs = Set(leafRows.map { $0[4] })
        let labelRows = records(snapshot.labelsCSV).dropFirst()
        #expect(ExportBuilder.leafColumns[2] == "branch_id" && ExportBuilder.leafColumns[4] == "leaf_id")
        #expect(ExportBuilder.labelColumns[1] == "branch_id" && ExportBuilder.labelColumns[2] == "leaf_id")
        #expect(leafRows.allSatisfy { branchIDs.contains($0[2]) })
        #expect(labelRows.allSatisfy { branchIDs.contains($0[1]) && leafIDs.contains($0[2]) })
    }

    @Test func treeRowsCarryCollectorIDAndProtocol() {
        let rows = records(snapshot().treesCSV)
        let header = ExportBuilder.treeColumns
        let idIndex = header.firstIndex(of: "collector_id") ?? 0
        let protocolIndex = header.firstIndex(of: "protocol_id") ?? 0
        let versionIndex = header.firstIndex(of: "protocol_version") ?? 0
        for row in rows.dropFirst() {
            #expect(row[idIndex] == Tree.sampleCollectorID)
            #expect(row[protocolIndex] == "holly")
            #expect(row[versionIndex] == "1")
        }
    }

    @Test func leafRowsSummariseTheirLabels() {
        let rows = records(snapshot().leavesCSV).dropFirst()
        let labelsIndex = ExportBuilder.leafColumns.firstIndex(of: "labels") ?? 0
        #expect(rows.contains { $0[labelsIndex] == "mine=1;chewing" })
        #expect(rows.contains { $0[labelsIndex] == "none;puncture" })
    }

    @Test func everyRowCarriesTheExportID() {
        let snapshot = snapshot()
        let treeRows = records(snapshot.treesCSV).dropFirst()
        let leafRows = records(snapshot.leavesCSV).dropFirst()
        let treeIndex = ExportBuilder.treeColumns.firstIndex(of: "export_id") ?? 0
        let leafIndex = ExportBuilder.leafColumns.firstIndex(of: "export_id") ?? 0
        #expect(treeRows.allSatisfy { $0[treeIndex] == exportID.uuidString })
        #expect(leafRows.allSatisfy { $0[leafIndex] == exportID.uuidString })
    }

    @Test func photoFilesStartWithTheTreeUUID() throws {
        let snapshot = snapshot()
        let photo = try #require(snapshot.photos.first)
        let tree = try #require(trees.first { $0.photo != nil })
        #expect(photo.fileName.hasPrefix(tree.id.uuidString + "_"))
        #expect(photo.fileName.hasSuffix(".jpg"))
        #expect(photo.folder == ExportBuilder.photosFolder)
        #expect(snapshot.treesCSV.contains(photo.fileName))
    }

    @Test func dbhIsWrittenInCentimetres() {
        #expect(snapshot().treesCSV.contains(",18.5,"))
    }

    @Test func folderNameDropsUnsafeCharacters() {
        #expect(snapshot().folderName.hasPrefix("HollyExport_RD1_"))
        #expect(ExportBuilder.folderName(collector: "", date: date).hasPrefix("HollyExport_Unknown_"))
    }

    @Test func zipIsWrittenToDisk() async throws {
        let zipURL = try await ExportPackager.writeZip(snapshot())
        let data = try Data(contentsOf: zipURL)
        #expect(data.prefix(2) == Data("PK".utf8))
    }
}
