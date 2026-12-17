//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LeafScoreScoringTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData
import Testing
@testable import Ilex

/// Tests for the clean/damage exclusivity rule and leaf bookkeeping.
@MainActor
struct LeafScoreScoringTests {
    private let container = ModelContainerFactory.makeInMemory()

    private func makeTreeWithLeaf() -> (Tree, LeafScore) {
        let tree = Tree(treeNumber: 1, createdAt: Date(timeIntervalSince1970: 0))
        container.mainContext.insert(tree)
        let leaf = tree.addLeaf(in: container.mainContext)
        return (tree, leaf)
    }

    @Test func newLeafIsUnscored() {
        let (_, leaf) = makeTreeWithLeaf()
        #expect(!leaf.isScored)
        #expect(leaf.damages.isEmpty)
    }

    @Test func markingCleanClearsEveryDamageType() {
        let (_, leaf) = makeTreeWithLeaf()
        leaf.toggle(.miner)
        leaf.toggle(.holes)
        leaf.toggleClean()
        #expect(leaf.isClean)
        #expect(leaf.damages.isEmpty)
    }

    @Test func markingDamageClearsClean() {
        let (_, leaf) = makeTreeWithLeaf()
        leaf.toggleClean()
        leaf.toggle(.caterpillar)
        #expect(!leaf.isClean)
        #expect(leaf.damages == [.caterpillar])
    }

    @Test func damageTypesCombine() {
        let (_, leaf) = makeTreeWithLeaf()
        for damage in LeafDamage.allCases {
            leaf.toggle(damage)
        }
        #expect(leaf.damages == LeafDamage.allCases)
        leaf.toggle(.holes)
        #expect(leaf.damages == [.miner, .caterpillar, .other])
    }

    @Test func scoringALeafTouchesItsTree() {
        let (tree, leaf) = makeTreeWithLeaf()
        let before = tree.updatedAt
        leaf.toggle(.miner)
        #expect(tree.updatedAt > before)
    }

    @Test func emptyNotesAreStoredAsNil() {
        let (_, leaf) = makeTreeWithLeaf()
        leaf.setNotes("galls")
        #expect(leaf.notes == "galls")
        leaf.setNotes("")
        #expect(leaf.notes == nil)
    }
}
