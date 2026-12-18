//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ImportTests.swift
//  IlexTests
//
//  The field-test fixture copies the first build's column layout with made-up
//  values; real exports stay out of the repository.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData
import Testing
import UIKit
@testable import Ilex

/// Tests reading zips and CSVs, and importing both export formats.
@MainActor
struct ImportTests {
    // MARK: - Fixtures

    /// Zips a folder the way the export does (Foundation's deflate zip).
    private static func zip(folder: URL) throws -> Data {
        var result: Data?
        var coordinationError: NSError?
        NSFileCoordinator().coordinate(readingItemAt: folder, options: .forUploading, error: &coordinationError) {
            result = try? Data(contentsOf: $0)
        }
        if let coordinationError { throw coordinationError }
        return try #require(result)
    }

    private static func tinyJPEG(_ color: UIColor) throws -> Data {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }
        return try #require(image.jpegData(compressionQuality: 0.8))
    }

    static let treeA = "11111111-1111-1111-1111-111111111111"
    static let treeB = "22222222-2222-2222-2222-222222222222"
    static let photoA = "33333333-3333-3333-3333-333333333333"

    /// A field-test export: tree A with two leaves and a photo, tree B with neither.
    private static func fieldTestZip() throws -> Data {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        let folder = root.appending(path: "HollyExport_Unknown_2026-12-17_1500")
        try FileManager.default.createDirectory(at: folder.appending(path: "photos"), withIntermediateDirectories: true)
        let trees = """
            \u{FEFF}tree_id,tree_label,tree_number,collector,sex,dbh_cm,latitude,longitude,altitude_m,\
            horizontal_accuracy_m,position_spread_m,gps_readings,leaves_collected,seeds_collected,leaves_scored,\
            created_at,updated_at,exported_on,export_id,app_version,notes,photo_files\r
            \(treeA),3,3,,male,32.0,37.5000000,-77.4000000,59.9,2.4,0.1,20,4,0,2,2026-12-17T14:42:06-05:00,\
            2026-12-17T14:54:49-05:00,2026-12-18T09:24:39-05:00,E,1.0 (1),"Big tree, by the ""old"" gate",\
            \(treeA)_\(photoA).jpg\r
            \(treeB),4,4,,,,,,,,,0,0,0,0,2026-12-17T15:00:00-05:00,2026-12-17T15:00:00-05:00,\
            2026-12-18T09:24:39-05:00,E,1.0 (1),,\r

            """
        let leaves = """
            \u{FEFF}tree_id,tree_label,leaf_id,leaf_number,clean,miner,caterpillar,holes,other,notes,exported_on,export_id\r
            \(treeA),3,44444444-4444-4444-4444-444444444442,2,FALSE,TRUE,TRUE,FALSE,FALSE,two mines,x,E\r
            \(treeA),3,44444444-4444-4444-4444-444444444441,1,TRUE,FALSE,FALSE,FALSE,FALSE,,x,E\r

            """
        try Data(trees.utf8).write(to: folder.appending(path: "trees.csv"))
        try Data(leaves.utf8).write(to: folder.appending(path: "leaves.csv"))
        try tinyJPEG(.green).write(to: folder.appending(path: "photos/\(treeA)_\(photoA).jpg"))
        defer { try? FileManager.default.removeItem(at: root) }
        return try zip(folder: folder)
    }

    /// A zip with one stored (uncompressed) file, written by hand.
    private static func storedZip(path: String, contents: Data, crc: UInt32? = nil) -> Data {
        func u16(_ v: Int) -> [UInt8] { [UInt8(v & 0xFF), UInt8(v >> 8 & 0xFF)] }
        func u32(_ v: UInt32) -> [UInt8] { u16(Int(v & 0xFFFF)) + u16(Int(v >> 16)) }
        let name = Array(path.utf8)
        let checksum = crc ?? ZipArchive.crc32(contents)
        let size = UInt32(contents.count)
        var bytes: [UInt8] = u32(0x0403_4B50) + u16(20) + u16(0) + u16(0) + u16(0) + u16(0)
            + u32(checksum) + u32(size) + u32(size) + u16(name.count) + u16(0) + name + Array(contents)
        let directory = bytes.count
        bytes += u32(0x0201_4B50) + u16(20) + u16(20) + u16(0) + u16(0) + u16(0) + u16(0)
            + u32(checksum) + u32(size) + u32(size) + u16(name.count) + u16(0) + u16(0) + u16(0) + u16(0)
            + u32(0) + u32(0) + name
        let directorySize = bytes.count - directory
        bytes += u32(0x0605_4B50) + u16(0) + u16(0) + u16(1) + u16(1)
            + u32(UInt32(directorySize)) + u32(UInt32(directory)) + u16(0)
        return Data(bytes)
    }

    // MARK: - CSV and zip

    @Test func csvHandlesQuotesCommasLineBreaksAndBOM() {
        let table = CSVTable("\u{FEFF}a,b,c\r\n1,\"x, \"\"y\"\"\",\"line\nbreak\"\r\n2,,\n")
        #expect(table.header == ["a", "b", "c"])
        #expect(table.rows.count == 2)
        #expect(table.rows[0]["b"] == "x, \"y\"")
        #expect(table.rows[0]["c"] == "line\nbreak")
        #expect(table.rows[1]["a"] == "2" && table.rows[1]["c"] == "")
    }

    @Test func readsStoredEntriesAndChecksTheirCRC() throws {
        let contents = Data("hello holly".utf8)
        let archive = try ZipArchive(data: Self.storedZip(path: "x/trees.csv", contents: contents))
        #expect(archive.paths == ["x/trees.csv"])
        #expect(try archive.data(at: "x/trees.csv") == contents)
        let damaged = try ZipArchive(data: Self.storedZip(path: "a.txt", contents: contents, crc: 1))
        #expect(throws: ZipArchive.ReadError.self) { try damaged.data(at: "a.txt") }
        #expect(throws: ZipArchive.ReadError.self) { try ZipArchive(data: Data("not a zip".utf8)) }
    }

    @Test func crc32MatchesTheStandardCheckValue() {
        #expect(ZipArchive.crc32(Data("123456789".utf8)) == 0xCBF4_3926)
    }

    @Test func aZipWithoutTreesIsRefused() throws {
        let archive = try ZipArchive(data: Self.storedZip(path: "notes.txt", contents: Data("x".utf8)))
        #expect(throws: ExportContents.ReadError.self) { try ExportContents.read(archive: archive) }
    }

    // MARK: - Field-test exports

    @Test func fieldTestExportImportsLikeTheMigration() async throws {
        let contents = try await ExportContents.read(try Self.fieldTestZip())
        #expect(contents.format == .fieldTest)
        let container = ModelContainerFactory.makeInMemory()
        let summary = try ExportImporter.apply(contents, to: container.mainContext)
        #expect(summary == ImportSummary(treesAdded: 2, treesSkipped: 0, branches: 1, leaves: 2, labels: 3,
                                         images: 1, missingImages: 0, isFieldTest: true))

        let trees = TreeStatistics.allTrees(in: container.mainContext)
        let a = try #require(trees.first { $0.id.uuidString == Self.treeA })
        #expect(a.treeNumber == 3 && a.sex == .male && a.dbh == 32)
        #expect(a.latitude == 37.5 && a.longitude == -77.4 && a.sampleCountGPS == 20 && a.horizontalAccuracy == 2.4)
        #expect(a.leavesCollected == 4)
        #expect(a.notes == "Big tree, by the \"old\" gate")
        #expect(a.protocolVersion == ProtocolLibrary.legacyHollyVersion)
        #expect(a.photo?.id.uuidString == Self.photoA)
        #expect(a.exportedOn != nil && !a.needsExport)
        let branch = try #require(a.sortedBranches.first)
        #expect(branch.unit == IlexMigrationPlan.unknownUnit)
        #expect(branch.sortedLeaves.map(\.position) == [1, 2])
        #expect(branch.sortedLeaves[0].labelCode == "clean")
        #expect(branch.sortedLeaves[1].labelCode == "miner;caterpillar")
        #expect(branch.sortedLeaves[1].notes == "two mines")

        let b = try #require(trees.first { $0.id.uuidString == Self.treeB })
        #expect(!b.hasLocation && b.sex == nil && b.sortedBranches.isEmpty)
        #expect(b.protocolVersion == ProtocolLibrary.currentVersion)
    }

    @Test func importingTwiceAddsNothing() async throws {
        let contents = try await ExportContents.read(try Self.fieldTestZip())
        let container = ModelContainerFactory.makeInMemory()
        _ = try ExportImporter.apply(contents, to: container.mainContext)
        let again = try ExportImporter.apply(contents, to: container.mainContext)
        #expect(again.treesAdded == 0 && again.treesSkipped == 2)
        #expect(TreeStatistics.count(in: container.mainContext) == 2)
        #expect(again.message == "No new trees. 2 trees already on this phone left as they were.")
    }

    // MARK: - Current exports

    @Test func currentExportsRoundTrip() async throws {
        let source = ModelContainerFactory.makePreview()
        let trees = TreeStatistics.allTrees(in: source.mainContext)
        let original = try #require(trees.first { $0.sex == .female })
        let branch = try #require(original.sortedBranches.first)
        let leaf = try #require(branch.sortedLeaves.first)
        leaf.imageData = try Self.tinyJPEG(.red)
        leaf.areaMM2 = 812.5
        branch.compassHeading = 12
        let label = try #require(leaf.sortedLabels.first)
        label.confidence = 0.8
        label.verifiedBy = "ABC"
        let processedAt = Date(timeIntervalSince1970: 1_800_000_000)
        let card = BranchPhoto(imageData: try Self.tinyJPEG(.blue), pixelsPerMM: 10.25)
        source.mainContext.insert(card)
        card.branch = branch
        card.markersFound = 4
        card.leavesFound = 3
        card.processedAt = processedAt
        card.processingNote = "Two leaves touching"
        let unprocessed = BranchPhoto(imageData: try Self.tinyJPEG(.green))
        source.mainContext.insert(unprocessed)
        unprocessed.branch = branch
        leaf.photoID = card.id
        leaf.outline = "[[1.5,2],[30,4.25],[12,40]]"

        let snapshot = ExportBuilder.snapshot(of: trees, collector: "RD", date: .now, exportID: UUID(),
                                              appVersion: "test")
        // Its own folder: other tests export at the same time, and each export empties its folder.
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        let zipURL = try await ExportPackager.writeZip(snapshot, in: folder)
        let contents = try await ExportContents.read(try Data(contentsOf: zipURL))
        #expect(contents.format == .current)

        let target = ModelContainerFactory.makeInMemory()
        let summary = try ExportImporter.apply(contents, to: target.mainContext)
        #expect(summary.treesAdded == trees.count && summary.missingImages == 0)
        #expect(summary.leaves == trees.flatMap(\.allLeaves).count)

        let copy = try #require(TreeStatistics.tree(id: original.id, in: target.mainContext))
        #expect(copy.label == original.label && copy.sex == .female && copy.collectorID == original.collectorID)
        #expect(copy.protocolVersion == original.protocolVersion)
        #expect(copy.photo?.id == original.photo?.id)
        #expect(copy.sortedBranches.map(\.unit) == original.sortedBranches.map(\.unit))
        #expect(copy.allLeaves.map(\.labelCode) == original.allLeaves.map(\.labelCode))
        let copiedBranch = try #require(copy.sortedBranches.first)
        #expect(copiedBranch.id == branch.id && copiedBranch.compassHeading == 12)
        let copiedLeaf = try #require(copiedBranch.sortedLeaves.first)
        #expect(copiedLeaf.id == leaf.id && copiedLeaf.areaMM2 == 812.5 && copiedLeaf.imageData == leaf.imageData)
        #expect(copiedLeaf.photoID == card.id && copiedLeaf.outline == leaf.outline)
        let copiedCard = try #require(copiedBranch.sortedPhotos.first { $0.id == card.id })
        #expect(copiedCard.markersFound == 4 && copiedCard.leavesFound == 3 && copiedCard.pixelsPerMM == 10.25)
        #expect(copiedCard.processingNote == "Two leaves touching")
        #expect(abs((copiedCard.processedAt ?? .distantPast).timeIntervalSince(processedAt)) < 1)
        let copiedUnprocessed = try #require(copiedBranch.sortedPhotos.first { $0.id == unprocessed.id })
        #expect(copiedUnprocessed.processedAt == nil && copiedUnprocessed.markersFound == 0)
        let copiedLabel = try #require(copiedLeaf.sortedLabels.first)
        #expect(copiedLabel.id == label.id && copiedLabel.confidence == 0.8 && copiedLabel.verifiedBy == "ABC")
        #expect(HerbivorySummary(leaves: copy.allLeaves).slices.map(\.leaves)
                == HerbivorySummary(leaves: original.allLeaves).slices.map(\.leaves))
    }
}
