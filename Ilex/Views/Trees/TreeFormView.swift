//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeFormView.swift
//  Ilex
//
//  Every edit goes through binding(_:) so updatedAt only moves when a value
//  really changes; export and the R deduplication rule depend on it.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// Editor for one tree: sex, DBH, notes, photo, lab collections, branches and location.
struct TreeFormView: View {
    @Environment(\.modelContext) private var modelContext
    let tree: Tree
    private let capturesLocationOnAppear: Bool
    @State private var capture = LocationCapture()
    @AppStorage(SettingsKey.targetReadings) private var targetReadings = LocationCapture.defaultTargetReadings
    @State private var hasStartedAutomaticCapture = false

    // MARK: - Initialization

    /// Creates the tree editor.
    ///
    /// - Parameters:
    ///   - tree: Tree to edit.
    ///   - capturesLocationOnAppear: Starts background GPS capture straight away if the tree has no
    ///     position yet, as for a tree that was just added.
    init(tree: Tree, capturesLocationOnAppear: Bool = false) {
        self.tree = tree
        self.capturesLocationOnAppear = capturesLocationOnAppear
    }

    // MARK: - Body

    var body: some View {
        Form {
            TreeHeroSection(tree: tree, isLocating: capture.isCapturing)
            Section("Tree") {
                LabeledContent("Sex") {
                    Picker("Sex", selection: binding(\.sex)) {
                        Text("Unknown").tag(TreeSex?.none)
                        ForEach(TreeSex.allCases) { sex in
                            Text(sex.title).tag(Optional(sex))
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                LabeledContent("DBH (cm)") {
                    TextField("Not measured", value: binding(\.dbh), format: .number.precision(.fractionLength(0...1)))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                }
                TextField("Notes about this tree", text: notesBinding, axis: .vertical)
                    .lineLimit(Constants.notesLineRange)
            }
            TreePhotoSection(tree: tree)
            Section("Collected for the Lab") {
                CountField(title: "Leaves", value: binding(\.leavesCollected))
                CountField(title: "Seeds", value: binding(\.seedsCollected))
            }
            branchSection
            TreeLocationSection(tree: tree, capture: capture)
            TreeLandCoverSection(tree: tree)
        }
        .navigationTitle("Tree \(tree.label)")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard capturesLocationOnAppear, !hasStartedAutomaticCapture, !tree.hasLocation else { return }
            hasStartedAutomaticCapture = true
            capture.start(targetReadings: targetReadings)
        }
        .onChange(of: capture.phase) { _, phase in
            if case .finished(let position?) = phase {
                tree.apply(position)
            }
        }
        .onDisappear {
            // Leaving the form keeps whatever was collected; sampleCountGPS records how many readings that was.
            if let position = capture.finish() {
                tree.apply(position)
            }
        }
    }

    // MARK: - Sections

    private var branchSection: some View {
        Section {
            ForEach(tree.displayedUnits) { unit in
                NavigationLink {
                    BranchView(tree: tree, unit: unit)
                } label: {
                    BranchRow(unit: unit, branch: tree.branch(for: unit.key))
                }
            }
        } header: {
            Text(tree.samplingProtocol.unitNamePlural)
        } footer: {
            if tree.labelledLeafCount > 0 {
                Text("""
                    \(tree.labelledLeafCount) leaves labelled on \(tree.sampledBranchCount) of \
                    \(tree.samplingProtocol.units.count) \(tree.samplingProtocol.unitNamePlural.lowercased())
                    """)
            }
        }
    }

    // MARK: - Bindings

    private func binding<Value: Equatable>(_ keyPath: ReferenceWritableKeyPath<Tree, Value>) -> Binding<Value> {
        Binding(get: { tree[keyPath: keyPath] },
                set: { newValue in
                    guard tree[keyPath: keyPath] != newValue else { return }
                    tree[keyPath: keyPath] = newValue
                    tree.touch()
                })
    }

    private var notesBinding: Binding<String> {
        Binding(get: { tree.notes ?? "" },
                set: { text in
                    let newValue = text.isEmpty ? nil : text
                    guard tree.notes != newValue else { return }
                    tree.notes = newValue
                    tree.touch()
                })
    }
}

// MARK: - Previews

#Preview {
    let container = ModelContainerFactory.makePreview()
    NavigationStack {
        TreeFormView(tree: Tree.previewSample(in: container))
    }
    .modelContainer(container)
}
