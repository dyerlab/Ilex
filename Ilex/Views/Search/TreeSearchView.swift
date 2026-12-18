//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeSearchView.swift
//  Ilex
//
//  The search tab, in the HIG's "standard tab" style: a landing page with
//  recently worked-on trees before anything is typed, a scope bar for sex, and
//  results from tree labels, collectors and notes (tree, branch and leaf).
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// Which trees a search covers.
enum TreeSearchScope: String, CaseIterable, Identifiable {
    case all
    case female
    case male
    case unknown

    var id: String { rawValue }

    /// Scope bar title.
    var title: LocalizedStringResource {
        switch self {
        case .all: "All"
        case .female: "Female"
        case .male: "Male"
        case .unknown: "Unknown"
        }
    }

    /// Whether a tree is in the scope.
    func includes(_ tree: Tree) -> Bool {
        switch self {
        case .all: true
        case .female: tree.sex == .female
        case .male: tree.sex == .male
        case .unknown: tree.sex == nil
        }
    }
}

/// Search across all trees.
struct TreeSearchView: View {
    /// How many trees the landing page offers.
    private static let recentCount = 8

    @Query(sort: \Tree.updatedAt, order: .reverse) private var trees: [Tree]
    @State private var text = ""
    @State private var scope = TreeSearchScope.all

    var body: some View {
        List {
            if isBrowsing {
                if !recent.isEmpty {
                    Section("Recently Updated") {
                        ForEach(recent) { tree in
                            row(tree)
                        }
                    }
                }
            } else {
                Section {
                    ForEach(results) { tree in
                        row(tree)
                    }
                } header: {
                    if !results.isEmpty {
                        Text("^[\(results.count) tree](inflect: true)")
                    }
                }
            }
        }
        .overlay {
            if trees.isEmpty {
                ContentUnavailableView("No Trees Yet", systemImage: "tree",
                                       description: Text("Trees you record appear here to search."))
            } else if !isBrowsing, results.isEmpty {
                if text.isEmpty {
                    ContentUnavailableView("No \(String(localized: scope.title)) Trees", systemImage: "tree")
                } else {
                    ContentUnavailableView.search(text: text)
                }
            }
        }
        .navigationTitle("Search")
        .searchable(text: $text, prompt: "Tree, collector or notes")
        .searchScopes($scope, activation: .onSearchPresentation) {
            ForEach(TreeSearchScope.allCases) { scope in
                Text(scope.title).tag(scope)
            }
        }
    }

    // MARK: - Results

    /// Nothing typed and no scope chosen: show the landing page.
    private var isBrowsing: Bool {
        text.trimmingCharacters(in: .whitespaces).isEmpty && scope == .all
    }

    private var recent: [Tree] {
        Array(trees.prefix(Self.recentCount))
    }

    private var results: [Tree] {
        let query = text.trimmingCharacters(in: .whitespaces)
        return trees
            .filter(scope.includes)
            .filter { query.isEmpty || Self.matches($0, query) }
            .sorted { $0.treeNumber < $1.treeNumber }
    }

    /// Whether a tree's label, collector or any of its notes contain the text.
    static func matches(_ tree: Tree, _ query: String) -> Bool {
        let fields: [String?] = [tree.label, tree.collector, tree.notes]
            + tree.sortedBranches.map(\.notes)
            + tree.allLeaves.map(\.notes)
        return fields.contains { $0?.localizedStandardContains(query) == true }
    }

    private func row(_ tree: Tree) -> some View {
        NavigationLink(value: AppRoute.tree(tree)) {
            TreeRow(tree: tree)
        }
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        TreeSearchView()
    }
    .modelContainer(ModelContainerFactory.makePreview())
}
