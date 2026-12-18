//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CardPhotoFlowTests.swift
//  IlexTests
//
//  The path a card photo takes in the app: JPEG → card pipeline → leaves on the
//  branch → labelling order → export files.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData
import Testing
@testable import Ilex

/// Tests that a processed card photo becomes labelled-ready leaves and exported images.
@MainActor
struct CardPhotoFlowTests {
    private let container = ModelContainerFactory.makeInMemory()
    private var context: ModelContext { container.mainContext }

    /// A synthetic card photo as the camera would hand it over.
    private func cardPhotoJPEG() throws -> Data {
        let card = try #require(ProtocolLibrary.current.card)
        let photo = SyntheticCard.photograph(SyntheticCard.page(card: card),
                                             corners: SyntheticCard.obliqueCorners,
                                             size: SyntheticCard.photoSize)
        return try #require(photo.jpegData(quality: 0.9))
    }

    private func processedBranch(keepPhoto: Bool = true) async throws -> (Tree, Branch) {
        let card = try #require(ProtocolLibrary.current.card)
        let jpeg = try #require(await PhotoProcessor.cardJPEG(from: try cardPhotoJPEG()))
        let result = try #require(await CardProcessor.process(jpeg, card: card))
        let tree = Tree(treeNumber: 1)
        context.insert(tree)
        let branch = tree.branch(for: "N", in: context)
        branch.addCardPhoto(keepPhoto ? jpeg : nil, result: result, in: context)
        return (tree, branch)
    }

    @Test func aCardPhotoAddsOneLeafPerLeafWithImageAndArea() async throws {
        let (_, branch) = try await processedBranch()
        let photo = try #require(branch.sortedPhotos.first)
        #expect(photo.markersFound == 4)
        #expect(photo.leavesFound == SyntheticCard.defaultLeaves.count)
        #expect(branch.sortedLeaves.count == SyntheticCard.defaultLeaves.count)
        #expect(branch.sortedLeaves.map(\.position) == Array(1...SyntheticCard.defaultLeaves.count))
        for leaf in branch.sortedLeaves {
            #expect(leaf.imageData != nil)
            #expect(leaf.photoID == photo.id)
            #expect((leaf.areaMM2 ?? 0) > 1000)
            #expect(leaf.outline?.hasPrefix("[[") == true)
            #expect(!leaf.isLabelled)
        }
    }

    @Test func labellingWalksTheUnlabelledLeavesInOrder() async throws {
        let (_, branch) = try await processedBranch()
        let none = try #require(ProtocolLibrary.current.label("none"))
        let first = try #require(branch.nextUnlabelledLeaf(after: 0))
        #expect(first.position == 1)
        first.toggle(none, by: nil, in: context)
        #expect(branch.nextUnlabelledLeaf(after: 0)?.position == 2)
        #expect(branch.nextUnlabelledLeaf(after: 3)?.position == 4)
        #expect(branch.nextUnlabelledLeaf(after: 4) == nil)
    }

    @Test func notKeepingThePhotoKeepsTheRecordAndTheLeaves() async throws {
        let (_, branch) = try await processedBranch(keepPhoto: false)
        let photo = try #require(branch.sortedPhotos.first)
        #expect(photo.imageData == nil)
        #expect(photo.leavesFound == SyntheticCard.defaultLeaves.count)
        #expect(branch.sortedLeaves.allSatisfy { $0.imageData != nil })
    }

    @Test func deletingThePhotoKeepsItsLeaves() async throws {
        let (_, branch) = try await processedBranch()
        let photo = try #require(branch.sortedPhotos.first)
        branch.removePhoto(photo, in: context)
        #expect(branch.sortedPhotos.isEmpty)
        #expect(branch.sortedLeaves.count == SyntheticCard.defaultLeaves.count)
    }

    @Test func exportsCarryCardAndLeafImages() async throws {
        let (tree, branch) = try await processedBranch()
        let snapshot = ExportBuilder.snapshot(of: [tree], collector: "RD", date: .now, exportID: UUID(),
                                              appVersion: "test")
        let cards = snapshot.photos.filter { $0.folder == ExportBuilder.cardsFolder }
        let leaves = snapshot.photos.filter { $0.folder == ExportBuilder.leavesFolder }
        #expect(cards.count == 1)
        #expect(leaves.count == branch.sortedLeaves.count)
        #expect(leaves.allSatisfy { $0.fileName.hasPrefix("\(tree.id.uuidString)_\(branch.id.uuidString)_") })
        for leaf in leaves {
            #expect(snapshot.leavesCSV.contains(leaf.fileName))
        }
        #expect(snapshot.branchesCSV.contains(cards[0].fileName))
    }
}
