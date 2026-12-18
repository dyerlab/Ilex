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
//  Owns navigation and tree creation so the map and the list share one Add Tree
//  behaviour: a new tree opens its form with GPS capture already running.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// Root view: the map, with the tree list and tree forms pushed above it.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Tree.treeNumber) private var trees: [Tree]
    @State private var path: [AppRoute] = []
    @AppStorage(SettingsKey.collector) private var collector = ""
    @AppStorage(SettingsKey.nextTreeNumber) private var storedNextTreeNumber = 0

    // MARK: - Body

    var body: some View {
        NavigationStack(path: $path) {
            TreeMapView(addTree: addTree,
                        openTree: { path.append(.tree($0)) },
                        showList: { path.append(.treeList) },
                        showSettings: { path.append(.settings) })
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .treeList:
                        TreeListView(addTree: addTree)
                    case .tree(let tree, let capturesLocation):
                        TreeFormView(tree: tree, capturesLocationOnAppear: capturesLocation)
                    case .export:
                        ExportView()
                    case .settings:
                        SettingsView()
                    case .explore:
                        ExploreView()
                    }
                }
        }
    }

    // MARK: - Actions

    private func addTree() {
        let next = TreeNumbering.next(stored: storedNextTreeNumber, existing: trees.map(\.treeNumber))
        storedNextTreeNumber = next + 1
        let tree = Tree(treeNumber: next,
                        collector: collector.isEmpty ? nil : collector,
                        collectorID: CollectorIdentity.current())
        modelContext.insert(tree)
        // Save before navigating: a new model's identifier is temporary until the first save, and autosave
        // swapping it mid-navigation changes the route's identity, which rebuilds the form and drops the
        // GPS capture it just started. If the save fails, autosave retries and the form still opens.
        try? modelContext.save()
        path.append(.tree(tree, capturesLocation: true))
    }
}

// MARK: - Previews

#Preview {
    ContentView()
        .modelContainer(ModelContainerFactory.makePreview())
}
