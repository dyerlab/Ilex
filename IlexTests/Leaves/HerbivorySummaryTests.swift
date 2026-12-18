//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HerbivorySummaryTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import Ilex

/// Tests that each labelled leaf lands in exactly one herbivory category.
@MainActor
struct HerbivorySummaryTests {
    private let holly = ProtocolLibrary.find(id: "holly", version: 1)!

    private func category(_ keys: [String]) -> String? {
        HerbivorySummary.category(of: keys, in: holly)?.key
    }

    @Test func eachLeafGetsOneCategory() {
        #expect(category([]) == nil)
        #expect(category(["none"]) == HerbivoryCategory.clearKey)
        #expect(category(["none", "fungal"]) == HerbivoryCategory.clearKey)
        #expect(category(["fungal"]) == HerbivoryCategory.lookalikeKey)
        #expect(category(["mine"]) == "mine")
        #expect(category(["mine", "fungal"]) == "mine")
        #expect(category(["mine", "chewing"]) == HerbivoryCategory.multipleKey)
        #expect(category(["unsure"]) == HerbivoryCategory.unsureKey)
    }

    @Test func slicesAddUpToTheLabelledLeaves() {
        let entries: [(protocol: SamplingProtocol, labels: [(key: String, value: Int)])] = [
            (holly, [("none", 1)]),
            (holly, [("none", 1), ("fungal", 1)]),
            (holly, [("mine", 2)]),
            (holly, [("mine", 1), ("chewing", 1)]),
            (holly, [("mine_opened", 1)]),
            (holly, []),
        ]
        let summary = HerbivorySummary(entries: entries)
        #expect(summary.labelledLeaves == 5)
        #expect(summary.unlabelledLeaves == 1)
        #expect(summary.damagedLeaves == 3)
        #expect(summary.slices.map(\.leaves).reduce(0, +) == 5)
        #expect(summary.slices.map(\.category.key)
                == [HerbivoryCategory.clearKey, "mine", "mine_opened", HerbivoryCategory.multipleKey])
        #expect(summary.countTotals.map(\.title) == ["Leaf mine", "Opened mine"])
        #expect(summary.countTotals.map(\.total) == [3, 1])
        #expect(summary.damagedFraction == 0.6)
    }

    @Test func legacyFieldTestLabelsSummariseToo() throws {
        let legacy = try #require(ProtocolLibrary.find(id: "holly", version: 0))
        #expect(HerbivorySummary.category(of: ["clean"], in: legacy)?.key == HerbivoryCategory.clearKey)
        #expect(HerbivorySummary.category(of: ["miner"], in: legacy)?.key == "miner")
        #expect(HerbivorySummary.category(of: ["miner", "holes"], in: legacy)?.key == HerbivoryCategory.multipleKey)
    }

    @Test func sameNamedDamageAcrossProtocolsIsOneCategoryWithDistinctColors() throws {
        let legacy = try #require(ProtocolLibrary.find(id: "holly", version: 0))
        let current = try #require(ProtocolLibrary.find(id: "holly", version: 2))
        let summary = HerbivorySummary(entries: [
            (legacy, [(key: "miner", value: 1)]),
            (current, [(key: "mine", value: 2)]),
            (legacy, [(key: "caterpillar", value: 1)]),
            (current, [(key: "mine_opened", value: 1)]),
        ])
        // v0 "Miner" and v2 "Miner" merge; v0 "Caterpillar" and v2 "Miner out" stay apart.
        #expect(summary.slices.map(\.category.title) == ["Miner", "Caterpillar", "Miner out"])
        #expect(summary.slices.map(\.leaves) == [2, 1, 1])
        let indices = summary.slices.compactMap(\.category.damageIndex)
        #expect(Set(indices).count == indices.count, "each damage type gets its own colour")
    }

    @Test func everyLabelOnItsOwnGivesACategory() {
        for samplingProtocol in ProtocolLibrary.all {
            for label in samplingProtocol.labels {
                #expect(HerbivorySummary.category(of: [label.key], in: samplingProtocol) != nil,
                        "\(samplingProtocol.id) v\(samplingProtocol.version): \(label.key)")
            }
        }
    }

    @Test func eachDamageTypeHasItsOwnColour() {
        let damage = holly.labels.filter { $0.group == "herbivory" }
        let colors = damage.compactMap { HerbivorySummary.category(of: [$0.key], in: holly)?.color }
        #expect(Set(colors.map(\.description)).count == damage.count)
    }

    @Test func sampleTreeSummary() {
        let container = ModelContainerFactory.makePreview()
        let summary = HerbivorySummary(leaves: Tree.previewSample(in: container).allLeaves)
        #expect(summary.labelledLeaves == 6)
        #expect(summary.countTotals.first?.total == 3)
        #expect(HerbivorySummarySection.totalsLine(summary).contains("6 of 6 leaves labelled"))
    }
}
