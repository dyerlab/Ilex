//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeListView.swift
//  Ilex
//
//  Deletion asks first because a tree takes its leaf scores and photos with it.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// All recorded trees, with search, add and delete.
struct TreeListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Tree.treeNumber) private var trees: [Tree]
    @State private var searchText = ""
    @State private var treePendingDeletion: Tree?
    let addTree: () -> Void

    // MARK: - Body

    var body: some View {
        List {
            StudySummarySection(trees: filteredTrees)
            Section {
                ForEach(filteredTrees) { tree in
                    NavigationLink(value: AppRoute.tree(tree)) {
                        TreeRow(tree: tree)
                    }
                    .swipeActions {
                        Button("Delete", systemImage: "trash") {
                            treePendingDeletion = tree
                        }
                        .tint(.red)
                    }
                }
            } header: {
                if !filteredTrees.isEmpty {
                    Text("Trees")
                }
            }
        }
        .searchable(text: $searchText, prompt: "Label or notes")
        .overlay {
            if trees.isEmpty {
                ContentUnavailableView("No Trees Yet",
                                       systemImage: "tree",
                                       description: Text("Tap + to record your first tree."))
            } else if filteredTrees.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .navigationTitle("Trees")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink(value: AppRoute.explore) {
                    Label("Explore Data", systemImage: "chart.xyaxis.line")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button("Add Tree", systemImage: "plus", action: addTree)
            }
        }
        .confirmationDialog("Delete this tree?",
                            isPresented: isConfirmingDeletion,
                            titleVisibility: .visible,
                            presenting: treePendingDeletion) { tree in
            Button("Delete Tree \(tree.label)", role: .destructive) {
                modelContext.delete(tree)
            }
        } message: { tree in
            Text("Its \(tree.allLeaves.count) leaves, their labels and its photos are deleted too. This can't be undone.")
        }
    }

    // MARK: - Helpers

    private var filteredTrees: [Tree] {
        guard !searchText.isEmpty else { return trees }
        return trees.filter { tree in
            tree.label.localizedStandardContains(searchText)
                || (tree.notes ?? "").localizedStandardContains(searchText)
        }
    }

    private var isConfirmingDeletion: Binding<Bool> {
        Binding(get: { treePendingDeletion != nil },
                set: { if !$0 { treePendingDeletion = nil } })
    }

}

// MARK: - Previews

#Preview("Sample Trees") {
    NavigationStack {
        TreeListView(addTree: {})
    }
    .modelContainer(ModelContainerFactory.makePreview())
}

#Preview("Empty") {
    NavigationStack {
        TreeListView(addTree: {})
    }
    .modelContainer(ModelContainerFactory.makeInMemory())
}
