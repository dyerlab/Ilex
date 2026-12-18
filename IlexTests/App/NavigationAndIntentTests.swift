//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  NavigationAndIntentTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData
import Testing
@testable import Ilex

/// Tests the navigator, tree creation and the answers Siri reads out.
@MainActor
struct NavigationAndIntentTests {
    private let container = ModelContainerFactory.makePreview()
    private var context: ModelContext { container.mainContext }

    private func freshDefaults() -> UserDefaults {
        let name = "ilex.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func countsBySex() {
        // Samples: RD-1 female, RD-2 male, RD-3 unknown.
        #expect(TreeStatistics.count(in: context) == 3)
        #expect(TreeStatistics.count(sex: .some(.female), in: context) == 1)
        #expect(TreeStatistics.count(sex: .some(.male), in: context) == 1)
        #expect(TreeStatistics.count(sex: .some(nil), in: context) == 1)
    }

    @Test func lastSampledIsTheNewestTree() throws {
        let newest = Tree(treeNumber: 99)
        newest.createdAt = .now.addingTimeInterval(60)
        context.insert(newest)
        #expect(TreeStatistics.lastSampled(in: context)?.treeNumber == 99)
        #expect(TreeStatistics.tree(id: newest.id, in: context)?.treeNumber == 99)
        #expect(TreeStatistics.tree(id: UUID(), in: context) == nil)
    }

    @Test func spokenCounts() {
        #expect(CountTreesIntent.sentence(count: 12, sex: .female) == "You have 12 female trees.")
        #expect(CountTreesIntent.sentence(count: 1, sex: .male) == "You have 1 male tree.")
        #expect(CountTreesIntent.sentence(count: 1, sex: nil) == "You have 1 tree.")
        #expect(CountTreesIntent.sentence(count: 3, sex: .unknown) == "You have 3 trees of unknown sex.")
    }

    @Test func herbivorySentence() {
        let sentence = TreeStatistics.herbivorySentence(in: context)
        #expect(sentence.hasPrefix("Of 9 labelled leaves on 2 trees, 44% have herbivory."))
        #expect(sentence.hasSuffix("Females 67%, males 0%."))
        let empty = ModelContainerFactory.makeInMemory()
        #expect(TreeStatistics.herbivorySentence(in: empty.mainContext) == "No leaves have been labelled yet.")
    }

    @Test func showingATreeSwitchesToTheTreesTab() throws {
        let navigator = AppNavigator()
        navigator.selectedTab = .map
        navigator.treesPath = [.export]
        let tree = try #require(TreeStatistics.lastSampled(in: context))
        #expect(navigator.showTree(id: tree.id, in: context))
        #expect(navigator.selectedTab == .trees)
        #expect(navigator.treesPath == [.tree(tree)])
        #expect(!navigator.showTree(id: UUID(), in: context))
    }

    @Test func showRootPopsTheTab() {
        let navigator = AppNavigator()
        navigator.settingsPath = [.export]
        navigator.showRoot(of: .settings)
        #expect(navigator.selectedTab == .settings && navigator.settingsPath.isEmpty)
        navigator.showExplore()
        #expect(navigator.selectedTab == .trees && navigator.treesPath == [.explore])
    }

    @Test func newTreesOpenOverTheMap() {
        let navigator = AppNavigator()
        navigator.selectedTab = .settings
        let tree = navigator.addTree(in: context)
        #expect(navigator.selectedTab == .map)
        #expect(navigator.mapPath == [.tree(tree, capturesLocation: true)])
    }

    @Test func searchMatchesLabelsNotesAndScope() throws {
        let trees = TreeStatistics.allTrees(in: context)
        let female = try #require(trees.first { $0.sex == .female })
        #expect(TreeSearchView.matches(female, "RD-1"))
        #expect(TreeSearchView.matches(female, "south side"))
        #expect(!TreeSearchView.matches(female, "zzz"))
        #expect(TreeSearchScope.female.includes(female))
        #expect(!TreeSearchScope.male.includes(female))
        #expect(trees.filter(TreeSearchScope.unknown.includes).count == 1)
    }

    @Test func newTreesTakeTheNextNumberAndCollector() {
        let defaults = freshDefaults()
        defaults.set("JS", forKey: SettingsKey.collector)
        let empty = ModelContainerFactory.makeInMemory()
        let first = Tree.addNew(in: empty.mainContext, defaults: defaults)
        let second = Tree.addNew(in: empty.mainContext, defaults: defaults)
        #expect(first.treeNumber == 1 && second.treeNumber == 2)
        #expect(second.label == "JS-2")
        #expect(second.collectorID == CollectorIdentity.current(in: defaults))
        #expect(defaults.integer(forKey: SettingsKey.nextTreeNumber) == 3)
    }

    @Test func entitiesCarryTheTreesValues() throws {
        let tree = try #require(TreeStatistics.allTrees(in: context).first { $0.sex == .female })
        let entity = TreeEntity(tree)
        #expect(entity.id == tree.id)
        #expect(entity.label == "RD-1")
        #expect(entity.sex == "Female")
        #expect(entity.labelledLeaves == 6)
    }
}
