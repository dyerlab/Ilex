//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LeafScoringView.swift
//  Ilex
//
//  Scoring is a run: score a leaf, tap Next, repeat. An untouched leaf created by
//  this screen is removed when it closes, however it closes, so abandoned blank
//  leaves never reach the data.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// Sheet for scoring a tree's leaves one after another, or for editing one existing leaf.
struct LeafScoringView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let tree: Tree
    private let editedLeaf: LeafScore?
    @State private var leaf: LeafScore?
    @FocusState private var isEditingNotes: Bool

    // MARK: - Initialization

    /// Creates the scoring sheet.
    ///
    /// - Parameters:
    ///   - tree: Tree whose leaves are scored.
    ///   - leaf: An existing leaf to edit first; `nil` starts a new leaf.
    init(tree: Tree, editing leaf: LeafScore? = nil) {
        self.tree = tree
        self.editedLeaf = leaf
        _leaf = State(initialValue: leaf)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                if let leaf {
                    scoringContent(for: leaf)
                }
            }
            .navigationTitle(leaf.map { "Leaf \($0.position)" } ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .onAppear {
            if leaf == nil {
                leaf = tree.addLeaf(in: modelContext)
            }
        }
        .onDisappear(perform: discardBlankLeaf)
    }

    private func scoringContent(for leaf: LeafScore) -> some View {
        VStack(spacing: Constants.scoringSectionSpacing) {
            Text("Tree \(tree.label) · \(tree.scoredLeafCount) leaves scored")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            LeafCategoryBar(leaf: leaf)
            TextField("Notes about this leaf",
                      text: Binding(get: { leaf.notes ?? "" }, set: { leaf.setNotes($0) }),
                      axis: .vertical)
                .lineLimit(Constants.notesLineRange)
                .textFieldStyle(.roundedBorder)
                .focused($isEditingNotes)
            Spacer()
            Button(action: nextLeaf) {
                Label("Next Leaf", systemImage: "arrow.right")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .disabled(!leaf.isScored)
        }
        .padding()
    }

    // MARK: - Actions

    private func nextLeaf() {
        isEditingNotes = false
        leaf = tree.addLeaf(in: modelContext)
    }

    /// Removes the current leaf if this screen created it and nothing was recorded on it.
    private func discardBlankLeaf() {
        guard let leaf,
              leaf.persistentModelID != editedLeaf?.persistentModelID,
              !leaf.isScored,
              leaf.notes == nil else { return }
        tree.removeLeaf(leaf, in: modelContext)
    }
}

// MARK: - Previews

#Preview("New Leaves") {
    let container = ModelContainerFactory.makePreview()
    LeafScoringView(tree: Tree.previewSample(in: container))
        .modelContainer(container)
}

#Preview("Edit Leaf") {
    let container = ModelContainerFactory.makePreview()
    let tree = Tree.previewSample(in: container)
    LeafScoringView(tree: tree, editing: tree.sortedLeaves.last)
        .modelContainer(container)
}
