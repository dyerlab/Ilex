//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SamplingProtocolTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import Ilex

/// Tests that the bundled protocols load and are internally consistent.
struct SamplingProtocolTests {
    @Test func bothHollyVersionsAreBundled() {
        #expect(ProtocolLibrary.find(id: "holly", version: 0) != nil)
        #expect(ProtocolLibrary.find(id: "holly", version: 1) != nil)
        #expect(ProtocolLibrary.find(id: "holly", version: 2) != nil)
        #expect(ProtocolLibrary.current.version == ProtocolLibrary.currentVersion)
    }

    @Test func hollyV2IsTheFiveFieldCategoriesInOneRow() throws {
        let holly = ProtocolLibrary.current
        #expect(holly.version == 2)
        #expect(holly.labels.map(\.key) == ["none", "mine", "mine_opened", "chewing", "unsure"])
        #expect(holly.labels.map(\.title) == ["No herbivory", "Miner", "Miner out", "Chewing", "Unknown"])
        #expect(holly.labels.count <= LeafLabelPanel.compactLabelLimit)
        // The same keys as v1, so summaries and exports read both alike.
        let v1 = try #require(ProtocolLibrary.find(id: "holly", version: 1))
        for label in holly.labels {
            #expect(v1.label(label.key)?.group == label.group)
        }
        #expect(holly.card == v1.card)
    }

    @Test func hollyV1HasTheAgreedUnitsAndLabels() throws {
        let holly = try #require(ProtocolLibrary.find(id: "holly", version: 1))
        #expect(holly.units.map(\.key) == ["N", "E", "S", "W"])
        #expect(holly.labels.map(\.key)
                == ["none", "mine", "mine_opened", "chewing", "scraping", "fungal", "puncture", "tear", "unsure"])
        #expect(holly.label("mine")?.kind == .count)
        #expect(holly.label("mine_opened")?.kind == .count)
        #expect(holly.label("scraping")?.provisional == true)
        #expect(holly.label("unsure")?.exclusive == true)
    }

    @Test(arguments: ProtocolLibrary.all)
    func protocolIsConsistent(_ samplingProtocol: SamplingProtocol) {
        let groupKeys = Set(samplingProtocol.labelGroups.map(\.key))
        let labelKeys = samplingProtocol.labels.map(\.key)
        #expect(Set(labelKeys).count == labelKeys.count, "label keys must be unique")
        #expect(Set(samplingProtocol.units.map(\.key)).count == samplingProtocol.units.count)
        for label in samplingProtocol.labels {
            #expect(groupKeys.contains(label.group), "\(label.key) is in an unknown group")
            for excluded in label.excludesGroups {
                #expect(groupKeys.contains(excluded), "\(label.key) excludes an unknown group")
            }
        }
    }

    @Test func conflictsAreSymmetric() throws {
        let holly = try #require(ProtocolLibrary.find(id: "holly", version: 1))
        for first in holly.labels {
            for second in holly.labels {
                #expect(holly.conflicts(first, second) == holly.conflicts(second, first))
            }
            #expect(!holly.conflicts(first, first))
        }
        let none = try #require(holly.label("none"))
        let mine = try #require(holly.label("mine"))
        let fungal = try #require(holly.label("fungal"))
        #expect(holly.conflicts(none, mine))
        #expect(!holly.conflicts(none, fungal))
    }

    @Test func hollyCardDescribesFourDistinctMarkers() throws {
        let card = try #require(ProtocolLibrary.current.card)
        #expect(card.markerSizeMM == 25.4)
        #expect(Set(card.markers.map(\.corner)) == Set(CardCorner.allCases))
        for marker in card.markers {
            #expect(marker.bits.count == 4)
            #expect(marker.bits.allSatisfy { $0.count == 4 && $0.allSatisfy { "#.".contains($0) } })
            #expect(marker.centerMM.count == 2)
        }
        #expect(Set(card.markers.map(\.bits)).count == 4)
        let bottomRight = try #require(card.markers.first { $0.corner == .bottomRight })
        #expect(bottomRight.centerMM == [165.1, 228.6])
    }

    @Test func optionalLabelFieldsDefaultWhenMissing() throws {
        let json = Data("""
            {"key": "x", "title": "X", "group": "g"}
            """.utf8)
        let label = try JSONDecoder().decode(LabelSpec.self, from: json)
        #expect(label.kind == .presence)
        #expect(!label.exclusive)
        #expect(label.excludesGroups.isEmpty)
        #expect(!label.provisional)
    }
}
