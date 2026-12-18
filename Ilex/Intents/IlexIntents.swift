//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  IlexIntents.swift
//  Ilex
//
//  What Siri and Shortcuts can ask of Ilex. Answers come from `TreeStatistics`
//  so they match the screens; navigation goes through `AppNavigator.shared`.
//  Work touching SwiftData runs on the main actor, where its models live.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import AppIntents
import Foundation
import SwiftData

/// "How many female trees do we have in Ilex?"
struct CountTreesIntent: AppIntent {
    static let title: LocalizedStringResource = "Count Trees"
    static let description = IntentDescription("Counts the trees recorded on this phone, optionally of one sex.")

    @Parameter(title: "Sex")
    var sex: TreeSexOption?

    init() {}

    init(sex: TreeSexOption?) {
        self.sex = sex
    }

    static var parameterSummary: some ParameterSummary {
        Summary("Count \(\.$sex) trees")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        let option = sex
        let count = await MainActor.run {
            TreeStatistics.count(sex: option.map { choice -> TreeSex? in choice.sex }, in: ModelContainerFactory.shared.mainContext)
        }
        return .result(value: count, dialog: IntentDialog(stringLiteral: Self.sentence(count: count, sex: option)))
    }

    /// "You have 12 female trees." / "You have 1 tree."
    static func sentence(count: Int, sex: TreeSexOption?) -> String {
        let phrase: AttributedString = switch sex {
        case .female: AttributedString(localized: "^[\(count) female tree](inflect: true)")
        case .male: AttributedString(localized: "^[\(count) male tree](inflect: true)")
        case .unknown: AttributedString(localized: "^[\(count) tree](inflect: true) of unknown sex")
        case nil: AttributedString(localized: "^[\(count) tree](inflect: true)")
        }
        return String(localized: "You have \(String(phrase.characters)).")
    }
}

/// "How much herbivory is there in Ilex?"
nonisolated struct HerbivorySummaryIntent: AppIntent {
    static let title: LocalizedStringResource = "Herbivory Summary"
    static let description = IntentDescription("The share of labelled leaves with herbivory, overall and by sex.")

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let sentence = await MainActor.run {
            TreeStatistics.herbivorySentence(in: ModelContainerFactory.shared.mainContext)
        }
        return .result(value: sentence, dialog: IntentDialog(stringLiteral: sentence))
    }
}

/// "Show me the last tree we sampled in Ilex."
nonisolated struct OpenLastTreeIntent: AppIntent {
    static let title: LocalizedStringResource = "Show Last Tree"
    static let description = IntentDescription("Opens the most recently recorded tree.")
    static let supportedModes: IntentModes = .foreground(.immediate)

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let label = await MainActor.run { () -> String? in
            guard let tree = TreeStatistics.lastSampled(in: ModelContainerFactory.shared.mainContext) else { return nil }
            AppNavigator.shared.show(tree)
            return tree.label
        }
        guard let label else {
            return .result(dialog: "No trees have been recorded yet.")
        }
        return .result(dialog: "Here's tree \(label).")
    }
}

/// "Open tree RD-12 in Ilex", and opening a tree from Spotlight or Shortcuts.
struct OpenTreeIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open Tree"
    static let description = IntentDescription("Opens a tree.")
    static let supportedModes: IntentModes = .foreground(.immediate)

    @Parameter(title: "Tree")
    var target: TreeEntity

    func perform() async throws -> some IntentResult {
        let id = target.id
        await MainActor.run {
            _ = AppNavigator.shared.showTree(id: id, in: ModelContainerFactory.shared.mainContext)
        }
        return .result()
    }
}

/// "Show me the analytics in Ilex."
nonisolated struct ShowAnalyticsIntent: AppIntent {
    static let title: LocalizedStringResource = "Show Analytics"
    static let description = IntentDescription("Opens the Explore charts of herbivory, sex and land cover.")
    static let supportedModes: IntentModes = .foreground(.immediate)

    func perform() async throws -> some IntentResult {
        await MainActor.run { AppNavigator.shared.showExplore() }
        return .result()
    }
}

/// "Show the map in Ilex."
nonisolated struct ShowMapIntent: AppIntent {
    static let title: LocalizedStringResource = "Show Tree Map"
    static let description = IntentDescription("Opens the map of recorded trees.")
    static let supportedModes: IntentModes = .foreground(.immediate)

    func perform() async throws -> some IntentResult {
        await MainActor.run { AppNavigator.shared.showRoot(of: .map) }
        return .result()
    }
}

/// "Add a tree in Ilex."
nonisolated struct AddTreeIntent: AppIntent {
    static let title: LocalizedStringResource = "Add Tree"
    static let description = IntentDescription("Records a new tree and starts locating it.")
    static let supportedModes: IntentModes = .foreground(.immediate)

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let label = await MainActor.run {
            AppNavigator.shared.addTree(in: ModelContainerFactory.shared.mainContext).label
        }
        return .result(dialog: "Started tree \(label). Hold the phone near the tree while it locates.")
    }
}
