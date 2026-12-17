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
    @State private var newlyAddedTreeID: PersistentIdentifier?

    // MARK: - Body

    var body: some View {
        NavigationStack(path: $path) {
            TreeMapView(addTree: addTree,
                        openTree: { path.append(.tree($0)) },
                        showList: { path.append(.treeList) })
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .treeList:
                        TreeListView(addTree: addTree)
                    case .tree(let tree):
                        TreeFormView(tree: tree,
                                     capturesLocationOnAppear: tree.persistentModelID == newlyAddedTreeID)
                    }
                }
        }
    }

    // MARK: - Actions

    private func addTree() {
        // Highest number + 1 is a stand-in; step 7 replaces it with the stored per-collector counter.
        let next = (trees.map(\.treeNumber).max() ?? 0) + 1
        let tree = Tree(treeNumber: next)
        modelContext.insert(tree)
        newlyAddedTreeID = tree.persistentModelID
        path.append(.tree(tree))
    }
}

// MARK: - Previews

#Preview {
    ContentView()
        .modelContainer(ModelContainerFactory.makePreview())
}
