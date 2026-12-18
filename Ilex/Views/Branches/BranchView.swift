//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  BranchView.swift
//  Ilex
//
//  Opens for a unit (e.g. North) whether or not a branch has been recorded there;
//  the branch record is only created once something is entered.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// One sampling unit of a tree: card photos, leaves, labelling and notes.
struct BranchView: View {
    @Environment(\.modelContext) private var modelContext
    let tree: Tree
    let unit: SamplingUnitSpec
    @State private var scoringBranch: Branch?
    @State private var leafBeingEdited: Leaf?

    var body: some View {
        Form {
            if let card = tree.samplingProtocol.card {
                BranchCardSection(tree: tree, unit: unit, card: card) { branch in
                    scoringBranch = branch
                }
            }
            leafSection
            HerbivorySummarySection(leaves: branch?.sortedLeaves ?? [])
            Section("Notes") {
                TextField("Notes about this \(tree.samplingProtocol.unitName.lowercased())",
                          text: notesBinding,
                          axis: .vertical)
                    .lineLimit(Constants.notesLineRange)
            }
        }
        .navigationTitle("\(unit.title) \(tree.samplingProtocol.unitName)")
        .sheet(item: $scoringBranch) { branch in
            LeafScoringView(branch: branch)
        }
        .sheet(item: $leafBeingEdited) { leaf in
            if let branch = leaf.branch {
                LeafScoringView(branch: branch, editing: leaf)
            }
        }
    }

    // MARK: - Sections

    private var branch: Branch? {
        tree.branch(for: unit.key)
    }

    private var leafSection: some View {
        Section {
            ForEach(branch?.sortedLeaves ?? []) { leaf in
                Button {
                    leafBeingEdited = leaf
                } label: {
                    LeafRow(leaf: leaf)
                }
                .tint(.primary)
            }
            .onDelete(perform: deleteLeaves)
            Button("Label Leaves", systemImage: "leaf") {
                scoringBranch = tree.branch(for: unit.key, in: modelContext)
            }
        } header: {
            Text("Leaves")
        } footer: {
            if let branch, branch.labelledLeafCount > 0 {
                Text("\(branch.labelledLeafCount) labelled")
            }
        }
    }

    // MARK: - Actions

    private func deleteLeaves(at offsets: IndexSet) {
        guard let branch else { return }
        let leaves = branch.sortedLeaves
        for index in offsets {
            branch.removeLeaf(leaves[index], in: modelContext)
        }
        tree.removeBranchIfEmpty(branch, in: modelContext)
    }

    private var notesBinding: Binding<String> {
        Binding(get: { branch?.notes ?? "" },
                set: { text in
                    if let branch {
                        branch.setNotes(text)
                        tree.removeBranchIfEmpty(branch, in: modelContext)
                    } else if !text.isEmpty {
                        tree.branch(for: unit.key, in: modelContext).setNotes(text)
                    }
                })
    }
}

// MARK: - Previews

#Preview("Sampled") {
    let container = ModelContainerFactory.makePreview()
    let tree = Tree.previewSample(in: container)
    NavigationStack {
        BranchView(tree: tree, unit: tree.samplingProtocol.units[0])
    }
    .modelContainer(container)
}

#Preview("Not Sampled") {
    let container = ModelContainerFactory.makePreview()
    let tree = Tree.previewSample(in: container)
    NavigationStack {
        BranchView(tree: tree, unit: tree.samplingProtocol.units[3])
    }
    .modelContainer(container)
}
