//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LeafLabelTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData
import Testing
@testable import Ilex

/// Tests for the holly v1 label rules: exclusions, counts and bookkeeping.
@MainActor
struct LeafLabelTests {
    private let container = ModelContainerFactory.makeInMemory()
    private let collectorID = "TEST-COLLECTOR"
    /// The full v1 label set, with look-alikes, which v1 trees keep.
    private let holly = ProtocolLibrary.find(id: "holly", version: 1)!

    private var context: ModelContext { container.mainContext }

    private func makeLeaf() -> (Tree, Leaf) {
        let tree = Tree(treeNumber: 1, protocolVersion: 1, createdAt: Date(timeIntervalSince1970: 0))
        context.insert(tree)
        let leaf = tree.branch(for: "N", in: context).addLeaf(in: context)
        return (tree, leaf)
    }

    private func spec(_ key: String) throws -> LabelSpec {
        try #require(holly.label(key))
    }

    private func keys(_ leaf: Leaf) -> [String] {
        leaf.sortedLabels.map(\.key)
    }

    @Test func newLeafIsUnlabelled() {
        let (_, leaf) = makeLeaf()
        #expect(!leaf.isLabelled)
        #expect(leaf.labelCode.isEmpty)
    }

    @Test func noHerbivoryClearsHerbivoryLabels() throws {
        let (_, leaf) = makeLeaf()
        leaf.setCount(try spec("mine"), to: 2, by: collectorID, in: context)
        leaf.toggle(try spec("chewing"), by: collectorID, in: context)
        leaf.toggle(try spec("none"), by: collectorID, in: context)
        #expect(keys(leaf) == ["none"])
    }

    @Test func herbivoryClearsNoHerbivory() throws {
        let (_, leaf) = makeLeaf()
        leaf.toggle(try spec("none"), by: collectorID, in: context)
        leaf.setCount(try spec("mine"), to: 1, by: collectorID, in: context)
        #expect(keys(leaf) == ["mine"])
    }

    @Test func noHerbivoryCombinesWithLookAlikes() throws {
        let (_, leaf) = makeLeaf()
        leaf.toggle(try spec("fungal"), by: collectorID, in: context)
        leaf.toggle(try spec("none"), by: collectorID, in: context)
        leaf.toggle(try spec("puncture"), by: collectorID, in: context)
        #expect(keys(leaf) == ["none", "fungal", "puncture"])
    }

    @Test func herbivoryLabelsCombine() throws {
        let (_, leaf) = makeLeaf()
        leaf.setCount(try spec("mine"), to: 1, by: collectorID, in: context)
        leaf.setCount(try spec("mine_opened"), to: 2, by: collectorID, in: context)
        leaf.toggle(try spec("chewing"), by: collectorID, in: context)
        leaf.toggle(try spec("tear"), by: collectorID, in: context)
        #expect(keys(leaf) == ["mine", "mine_opened", "chewing", "tear"])
        #expect(leaf.labelCode == "mine=1;mine_opened=2;chewing;tear")
    }

    @Test func cantTellClearsEverything() throws {
        let (_, leaf) = makeLeaf()
        leaf.setCount(try spec("mine"), to: 3, by: collectorID, in: context)
        leaf.toggle(try spec("fungal"), by: collectorID, in: context)
        leaf.toggle(try spec("unsure"), by: collectorID, in: context)
        #expect(keys(leaf) == ["unsure"])
    }

    @Test func anyLabelClearsCantTell() throws {
        let (_, leaf) = makeLeaf()
        leaf.toggle(try spec("unsure"), by: collectorID, in: context)
        leaf.toggle(try spec("fungal"), by: collectorID, in: context)
        #expect(keys(leaf) == ["fungal"])
    }

    @Test func togglingTwiceTurnsALabelOff() throws {
        let (_, leaf) = makeLeaf()
        leaf.toggle(try spec("chewing"), by: collectorID, in: context)
        leaf.toggle(try spec("chewing"), by: collectorID, in: context)
        #expect(!leaf.isLabelled)
    }

    @Test func countsGoUpAndDownAndVanishAtZero() throws {
        let (_, leaf) = makeLeaf()
        let mine = try spec("mine")
        leaf.setCount(mine, to: 1, by: collectorID, in: context)
        leaf.setCount(mine, to: 4, by: collectorID, in: context)
        #expect(leaf.count(mine) == 4)
        #expect(leaf.labels?.count == 1)
        leaf.setCount(mine, to: 0, by: collectorID, in: context)
        #expect(leaf.count(mine) == 0)
        #expect(!leaf.isLabelled)
        leaf.setCount(mine, to: -2, by: collectorID, in: context)
        #expect(!leaf.isLabelled)
    }

    @Test func labelsRecordWhoSetThemAndHow() throws {
        let (_, leaf) = makeLeaf()
        leaf.toggle(try spec("chewing"), by: collectorID, in: context)
        let label = try #require(leaf.label("chewing"))
        #expect(label.labeledBy == collectorID)
        #expect(label.source == LabelSource.manual.rawValue)
        #expect(label.value == 1)
        #expect(label.verifiedBy == nil)
    }

    @Test func labellingTouchesTheTree() throws {
        let (tree, leaf) = makeLeaf()
        tree.updatedAt = Date(timeIntervalSince1970: 0)
        leaf.toggle(try spec("none"), by: collectorID, in: context)
        #expect(tree.updatedAt > Date(timeIntervalSince1970: 0))
    }

    @Test func summaryNamesLabelsAndCounts() throws {
        let (_, leaf) = makeLeaf()
        #expect(leaf.summary == "Not labelled")
        leaf.setCount(try spec("mine"), to: 2, by: collectorID, in: context)
        #expect(leaf.summary.contains("Leaf mine ×2"))
    }

    @Test func emptyNotesAreStoredAsNil() {
        let (_, leaf) = makeLeaf()
        leaf.setNotes("galls")
        #expect(leaf.notes == "galls")
        leaf.setNotes("")
        #expect(leaf.notes == nil)
    }

    @Test func legacyTreesUseTheFieldTestLabels() throws {
        let tree = Tree(treeNumber: 2, protocolVersion: ProtocolLibrary.legacyHollyVersion)
        context.insert(tree)
        let leaf = tree.branch(for: "unknown", in: context).addLeaf(in: context)
        let legacy = tree.samplingProtocol
        #expect(legacy.version == 0)
        leaf.toggle(try #require(legacy.label("miner")), by: collectorID, in: context)
        leaf.toggle(try #require(legacy.label("clean")), by: collectorID, in: context)
        #expect(keys(leaf) == ["clean"])
    }
}
