//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ProtocolUpgradeTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData
import Testing
@testable import Ilex

/// Tests moving holly v1 trees to v2.
@MainActor
struct ProtocolUpgradeTests {
    @Test func onlyTreesWithV2LabelsMove() throws {
        let container = ModelContainerFactory.makeInMemory()
        let context = container.mainContext
        let v1 = try #require(ProtocolLibrary.find(id: "holly", version: 1))

        func tree(_ number: Int, version: Int, labels: [String]) throws -> Tree {
            let tree = Tree(treeNumber: number, protocolVersion: version)
            context.insert(tree)
            let leaf = tree.branch(for: "N", in: context).addLeaf(in: context)
            for key in labels {
                leaf.toggle(try #require(v1.label(key)), by: nil, in: context)
            }
            return tree
        }
        let plain = try tree(1, version: 1, labels: ["chewing"])
        let lookalike = try tree(2, version: 1, labels: ["none", "fungal"])
        let empty = try tree(3, version: 1, labels: [])
        let legacy = try tree(4, version: 0, labels: [])

        #expect(ProtocolUpgrade.moveHollyV1TreesToV2(in: context) == 2)
        #expect(plain.protocolVersion == 2 && empty.protocolVersion == 2)
        #expect(lookalike.protocolVersion == 1)
        #expect(legacy.protocolVersion == 0)
        #expect(plain.allLeaves.first?.labelCode == "chewing")
        #expect(ProtocolUpgrade.moveHollyV1TreesToV2(in: context) == 0)
    }
}
