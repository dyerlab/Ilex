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
//  Labelling is a run: label a leaf, tap Next, repeat. The run first steps through
//  the branch's unlabelled leaves (those cut from card photos), then adds new blank
//  leaves for labelling without a photo. An untouched leaf created by
//  this screen is removed when it closes, however it closes, so abandoned blank
//  leaves never reach the data; a branch left with nothing on it goes too.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI
import UIKit

/// Sheet for labelling a branch's leaves one after another, or for editing one existing leaf.
struct LeafScoringView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let branch: Branch
    private let editedLeaf: Leaf?
    @State private var leaf: Leaf?
    @State private var collectorID = CollectorIdentity.current()
    @State private var zoomedImage: ZoomedImage?
    @State private var scrollPosition = ScrollPosition(edge: .top)
    @State private var isConfirmingDiscard = false
    @FocusState private var isEditingNotes: Bool

    // MARK: - Initialization

    /// Creates the labelling sheet.
    ///
    /// - Parameters:
    ///   - branch: Branch whose leaves are labelled.
    ///   - leaf: An existing leaf to edit; `nil` starts a new leaf.
    init(branch: Branch, editing leaf: Leaf? = nil) {
        self.branch = branch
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
                if leaf?.imageData != nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Discard Cut-Out", systemImage: "trash", role: .destructive) {
                            isConfirmingDiscard = true
                        }
                        .confirmationDialog("Discard this cut-out?", isPresented: $isConfirmingDiscard,
                                            titleVisibility: .visible) {
                            Button("Discard Cut-Out", role: .destructive, action: discardCurrentLeaf)
                        } message: {
                            Text("For leaves that didn't cut out properly. The card photo is kept.")
                        }
                    }
                }
            }
        }
        .onAppear {
            if leaf == nil {
                // A branch of cut-outs that are all labelled opens its first leaf, not a blank one.
                leaf = branch.nextUnlabelledLeaf(after: 0)
                    ?? branch.cutOutLeaves.first
                    ?? branch.addLeaf(in: modelContext)
            }
        }
        .onDisappear(perform: discardBlankLeaf)
        .fullScreenCover(item: $zoomedImage) { zoomed in
            ImageViewer(image: zoomed.image, title: zoomed.title)
        }
    }

    // Scrolls when space is short (landscape, a resized window, large text) while Next Leaf stays pinned.
    private func scoringContent(for leaf: Leaf) -> some View {
        ScrollView {
            VStack(spacing: Constants.scoringSectionSpacing) {
                Text(header)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let data = leaf.imageData, let image = UIImage(data: data) {
                    Button {
                        zoomedImage = ZoomedImage(image: image, title: String(localized: "Leaf \(leaf.position)"))
                    } label: {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .clipShape(.rect(cornerRadius: Constants.photoCornerRadius))
                            .overlay(alignment: .bottomTrailing) {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.footnote.bold())
                                    .padding(Constants.categoryBadgePadding)
                                    .glassEffect(.regular, in: .circle)
                                    .padding(Constants.categoryBadgePadding)
                            }
                            .frame(maxHeight: Constants.photoMaximumHeight)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Leaf \(leaf.position)"))
                    .accessibilityHint(Text("Opens the leaf full screen to zoom"))
                }
                LeafLabelPanel(leaf: leaf, collectorID: collectorID)
                TextField("Notes about this leaf",
                          text: Binding(get: { leaf.notes ?? "" }, set: { leaf.setNotes($0) }),
                          axis: .vertical)
                    .lineLimit(Constants.notesLineRange)
                    .textFieldStyle(.roundedBorder)
                    .focused($isEditingNotes)
            }
            .padding()
        }
        .scrollPosition($scrollPosition)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            Button(action: nextLeaf) {
                Group {
                    if isLastCutOut {
                        Label("Finish", systemImage: "checkmark")
                    } else {
                        Label("Next Leaf", systemImage: "arrow.right")
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .disabled(!leaf.isLabelled)
            .padding()
        }
    }

    private var header: String {
        let treeLabel = branch.tree?.label ?? ""
        let total = branch.sortedLeaves.count
        return String(localized: "Tree \(treeLabel) · \(branch.unitTitle) · \(branch.labelledLeafCount) of \(total) labelled")
    }

    // MARK: - Actions

    /// True when this branch's leaves come from card photos and no other leaf is left to label,
    /// so the next step is to finish rather than add a blank leaf.
    private var isLastCutOut: Bool {
        guard !branch.cutOutLeaves.isEmpty, let leaf else { return false }
        return !branch.sortedLeaves.contains { $0.persistentModelID != leaf.persistentModelID && !$0.isLabelled }
    }

    private func nextLeaf() {
        isEditingNotes = false
        if isLastCutOut {
            dismiss()
            return
        }
        let position = leaf?.position ?? 0
        leaf = branch.nextUnlabelledLeaf(after: position)
            ?? branch.nextUnlabelledLeaf(after: 0)
            ?? branch.addLeaf(in: modelContext)
        scrollPosition.scrollTo(edge: .top)
    }

    /// Deletes the current cut-out and moves to the next unlabelled leaf, or closes if none is left.
    private func discardCurrentLeaf() {
        guard let current = leaf else { return }
        let position = current.position
        isEditingNotes = false
        branch.removeLeaf(current, in: modelContext)
        let next = editedLeaf == nil
            ? branch.nextUnlabelledLeaf(after: position - 1) ?? branch.nextUnlabelledLeaf(after: 0)
            : nil
        leaf = next
        scrollPosition.scrollTo(edge: .top)
        if next == nil {
            dismiss()
        }
    }

    /// Removes the current leaf if this screen created it and nothing was recorded on it,
    /// then the branch if that left it empty.
    private func discardBlankLeaf() {
        if let leaf,
           leaf.persistentModelID != editedLeaf?.persistentModelID,
           !leaf.isLabelled,
           leaf.notes == nil,
           leaf.imageData == nil {
            branch.removeLeaf(leaf, in: modelContext)
        }
        branch.tree?.removeBranchIfEmpty(branch, in: modelContext)
    }
}

/// An image shown full screen from the label sheet.
private struct ZoomedImage: Identifiable {
    let id = UUID()
    let image: UIImage
    let title: String
}

// MARK: - Previews

#Preview("New Leaves") {
    let container = ModelContainerFactory.makePreview()
    if let branch = Tree.previewSample(in: container).sortedBranches.first {
        LeafScoringView(branch: branch)
            .modelContainer(container)
    }
}

#Preview("Edit Leaf") {
    let container = ModelContainerFactory.makePreview()
    if let branch = Tree.previewSample(in: container).sortedBranches.first {
        LeafScoringView(branch: branch, editing: branch.sortedLeaves.last)
            .modelContainer(container)
    }
}
