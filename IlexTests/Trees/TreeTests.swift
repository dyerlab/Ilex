//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData
import Testing
@testable import Ilex

/// Tests for tree labels, export state, branches, leaf numbering and applying a position.
@MainActor
struct TreeTests {
    private let container = ModelContainerFactory.makeInMemory()
    private let created = Date(timeIntervalSince1970: 0)

    private func makeTree(collector: String? = "RD") -> Tree {
        let tree = Tree(treeNumber: 12, collector: collector, createdAt: created)
        container.mainContext.insert(tree)
        return tree
    }

    @Test func labelCombinesCollectorAndNumber() {
        #expect(makeTree().label == "RD-12")
        #expect(makeTree(collector: nil).label == "12")
        #expect(makeTree(collector: "  ").label == "12")
    }

    @Test func newTreeNeedsExport() {
        #expect(makeTree().needsExport)
    }

    @Test func exportingDoesNotCountAsAnEdit() {
        let tree = makeTree()
        let exportTime = created.addingTimeInterval(60)
        tree.markExported(at: exportTime)
        #expect(tree.updatedAt == created)
        #expect(!tree.needsExport)
    }

    @Test func editingAfterExportNeedsExportAgain() {
        let tree = makeTree()
        tree.markExported(at: created.addingTimeInterval(60))
        tree.touch(created.addingTimeInterval(120))
        #expect(tree.needsExport)
    }

    @Test func removingALeafRenumbersTheRest() throws {
        let branch = makeTree().branch(for: "N", in: container.mainContext)
        let context = container.mainContext
        for _ in 0..<4 {
            branch.addLeaf(in: context)
        }
        let second = try #require(branch.sortedLeaves.dropFirst().first)
        branch.removeLeaf(second, in: context)
        #expect(branch.sortedLeaves.map(\.position) == [1, 2, 3])
    }

    @Test func leafPositionsRestartOnEachBranch() {
        let tree = makeTree()
        let context = container.mainContext
        let north = tree.branch(for: "N", in: context)
        let east = tree.branch(for: "E", in: context)
        north.addLeaf(in: context)
        north.addLeaf(in: context)
        #expect(east.addLeaf(in: context).position == 1)
    }

    @Test func aUnitGetsOneBranch() {
        let tree = makeTree()
        let context = container.mainContext
        let first = tree.branch(for: "N", in: context)
        let second = tree.branch(for: "N", in: context)
        #expect(first.id == second.id)
        #expect(tree.branches?.count == 1)
    }

    @Test func branchesFollowProtocolUnitOrder() {
        let tree = makeTree()
        let context = container.mainContext
        for unit in ["W", "N", "S"] {
            tree.branch(for: unit, in: context)
        }
        #expect(tree.sortedBranches.map(\.unit) == ["N", "S", "W"])
    }

    @Test func emptyBranchesAreRemovedButUsedOnesStay() {
        let tree = makeTree()
        let context = container.mainContext
        let empty = tree.branch(for: "N", in: context)
        let used = tree.branch(for: "E", in: context)
        used.setNotes("shaded")
        tree.removeBranchIfEmpty(empty, in: context)
        tree.removeBranchIfEmpty(used, in: context)
        #expect(tree.sortedBranches.map(\.unit) == ["E"])
    }

    @Test func unknownUnitsStillShowOnTheForm() {
        let tree = makeTree()
        tree.branch(for: "unknown", in: container.mainContext)
        #expect(tree.displayedUnits.map(\.key) == ["N", "E", "S", "W", "unknown"])
    }

    @Test func newTreesUseTheCurrentProtocol() {
        let tree = makeTree()
        #expect(tree.protocolID == ProtocolLibrary.currentID)
        #expect(tree.protocolVersion == ProtocolLibrary.currentVersion)
        #expect(tree.samplingProtocol.version == ProtocolLibrary.currentVersion)
    }

    @Test func sexRoundTripsThroughItsStoredCode() {
        let tree = makeTree()
        #expect(tree.sex == nil)
        tree.sex = .female
        #expect(tree.sexCode == "female")
        #expect(tree.sex == .female)
    }

    @Test func settingAPhotoReplacesTheOldOne() throws {
        let tree = makeTree()
        let context = container.mainContext
        tree.setPhoto(Data([1]), in: context)
        tree.setPhoto(Data([2]), in: context)
        #expect(tree.photos?.count == 1)
        #expect(tree.photo?.imageData == Data([2]))
        tree.removePhoto(in: context)
        #expect(tree.photo == nil)
    }

    @Test func applyingAPositionStoresItAndTouchesTheTree() throws {
        let tree = makeTree()
        let start = created
        let readings = [GPSReading(latitude: 37.5, longitude: -77.4, horizontalAccuracy: 4, timestamp: start)]
        let position = try #require(AveragedPosition(readings: readings, since: start, maximumAccuracy: 20))
        tree.apply(position)
        #expect(tree.hasLocation)
        #expect(tree.latitude == 37.5)
        #expect(tree.sampleCountGPS == 1)
        #expect(tree.updatedAt > created)
    }
}
