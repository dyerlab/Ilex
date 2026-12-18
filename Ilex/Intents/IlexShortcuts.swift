//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  IlexShortcuts.swift
//  Ilex
//
//  Phrases Siri recognises without any setup. Every phrase must contain the app
//  name; Siri matches the parameter values (female, male, unknown) from the
//  AppEnum's titles and synonyms.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import AppIntents

/// The App Shortcuts Ilex offers Siri, Spotlight and the Shortcuts app.
nonisolated struct IlexShortcuts: AppShortcutsProvider {
    static let shortcutTileColor: ShortcutTileColor = .grayGreen

    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: CountTreesIntent(), phrases: [
            "How many trees in \(.applicationName)",
            "How many trees do we have in \(.applicationName)",
            "How many \(\.$sex) trees in \(.applicationName)",
            "How many \(\.$sex) trees do we have in \(.applicationName)",
            "Count \(\.$sex) trees in \(.applicationName)",
        ], shortTitle: "Count Trees", systemImageName: "number")
        AppShortcut(intent: HerbivorySummaryIntent(), phrases: [
            "How much herbivory in \(.applicationName)",
            "How much herbivory is there in \(.applicationName)",
            "\(.applicationName) herbivory summary",
        ], shortTitle: "Herbivory", systemImageName: "leaf")
        AppShortcut(intent: OpenLastTreeIntent(), phrases: [
            "Show the last tree in \(.applicationName)",
            "Show me the last tree we sampled in \(.applicationName)",
            "Open the last tree in \(.applicationName)",
        ], shortTitle: "Last Tree", systemImageName: "tree")
        AppShortcut(intent: ShowAnalyticsIntent(), phrases: [
            "Show the analytics in \(.applicationName)",
            "Show me the analytics in \(.applicationName)",
            "Show \(.applicationName) analytics",
            "Explore \(.applicationName) data",
        ], shortTitle: "Analytics", systemImageName: "chart.xyaxis.line")
        AppShortcut(intent: ShowMapIntent(), phrases: [
            "Show the map in \(.applicationName)",
            "Show \(.applicationName) map",
        ], shortTitle: "Tree Map", systemImageName: "map")
        AppShortcut(intent: AddTreeIntent(), phrases: [
            "Add a tree in \(.applicationName)",
            "New tree in \(.applicationName)",
        ], shortTitle: "Add Tree", systemImageName: "plus")
    }
}
