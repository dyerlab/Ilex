//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ContentView.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// Root view: a tab per area, each with its own navigation stack driven by the `AppNavigator`.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppNavigator.self) private var navigator
    @AppStorage(SettingsKey.hasFinishedWelcome) private var hasFinishedWelcome = false

    // MARK: - Body

    var body: some View {
        @Bindable var navigator = navigator
        TabView(selection: $navigator.selectedTab) {
            Tab("Trees", systemImage: "list.bullet", value: AppTab.trees) {
                NavigationStack(path: $navigator.treesPath) {
                    TreeListView()
                        .appDestinations()
                }
            }
            Tab("Map", systemImage: "map", value: AppTab.map) {
                NavigationStack(path: $navigator.mapPath) {
                    TreeMapView(addTree: addTree,
                                openTree: { navigator.mapPath.append(.tree($0)) })
                        .appDestinations()
                }
            }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                NavigationStack(path: $navigator.settingsPath) {
                    SettingsView()
                        .appDestinations()
                }
            }
            Tab(value: AppTab.search, role: .search) {
                NavigationStack(path: $navigator.searchPath) {
                    TreeSearchView()
                        .appDestinations()
                }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .task { ProtocolUpgrade.moveHollyV1TreesToV2(in: modelContext) }
        .fullScreenCover(isPresented: Binding(get: { !hasFinishedWelcome },
                                              set: { if !$0 { hasFinishedWelcome = true } })) {
            WelcomeView()
        }
    }

    // MARK: - Actions

    private func addTree() {
        navigator.addTree(in: modelContext)
    }
}

extension View {
    /// The screens any tab can push.
    func appDestinations() -> some View {
        navigationDestination(for: AppRoute.self) { route in
            switch route {
            case .tree(let tree, let capturesLocation):
                TreeFormView(tree: tree, capturesLocationOnAppear: capturesLocation)
            case .export:
                ExportView()
            case .explore:
                ExploreView()
            }
        }
    }
}

// MARK: - Previews

#Preview {
    ContentView()
        .environment(AppNavigator())
        .modelContainer(ModelContainerFactory.makePreview())
}
