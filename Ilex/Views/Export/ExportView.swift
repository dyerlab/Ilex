//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExportView.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// Chooses which trees to export, builds the zip and hands it to the share sheet.
struct ExportView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Tree.treeNumber) private var trees: [Tree]
    @AppStorage(SettingsKey.collector) private var collector = ""
    @AppStorage(SettingsKey.lastExportDate) private var lastExportDate = 0.0
    @State private var scope = ExportScope.changed
    @State private var isBuilding = false
    @State private var package: ExportPackage?
    @State private var errorMessage: String?

    // MARK: - Body

    var body: some View {
        Form {
            Section {
                Picker("Include", selection: $scope) {
                    ForEach(ExportScope.allCases) { scope in
                        Text(scope.title).tag(scope)
                    }
                }
                .pickerStyle(.segmented)
            } footer: {
                Text(scope == .changed
                     ? "Trees never exported, or edited since they were last exported."
                     : "Every tree on this phone.")
            }
            Section("This Export") {
                LabeledContent("Trees", value: selectedTrees.count, format: .number)
                LabeledContent("Branches",
                               value: selectedTrees.map(\.sampledBranchCount).reduce(0, +),
                               format: .number)
                LabeledContent("Labelled leaves",
                               value: selectedTrees.map(\.labelledLeafCount).reduce(0, +),
                               format: .number)
                LabeledContent("Photos", value: selectedTrees.compactMap(\.photo).count, format: .number)
                LabeledContent("Collector", value: collector.isEmpty ? String(localized: "Not set") : collector)
            }
            Section {
                Button(action: buildPackage) {
                    if isBuilding {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Label("Export \(selectedTrees.count) Trees", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                }
                .disabled(selectedTrees.isEmpty || isBuilding)
            } footer: {
                if lastExportDate > 0 {
                    Text("Last export \(Date(timeIntervalSince1970: lastExportDate), format: .dateTime).")
                }
            }
        }
        .navigationTitle("Export")
        .sheet(item: $package) { package in
            ActivityView(items: [package.zipURL]) { completed in
                if completed {
                    markExported(package)
                }
            }
            .presentationDetents([.medium, .large])
        }
        .alert("Export Failed", isPresented: hasError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - Helpers

    private var selectedTrees: [Tree] {
        scope == .all ? trees : trees.filter(\.needsExport)
    }

    private var hasError: Binding<Bool> {
        Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })
    }

    // MARK: - Actions

    private func buildPackage() {
        let included = selectedTrees
        let date = Date.now
        let snapshot = ExportBuilder.snapshot(of: included,
                                              collector: collector,
                                              date: date,
                                              exportID: UUID(),
                                              appVersion: Bundle.main.appVersion)
        isBuilding = true
        Task {
            defer { isBuilding = false }
            do {
                let zipURL = try await ExportPackager.writeZip(snapshot)
                package = ExportPackage(zipURL: zipURL,
                                        exportDate: date,
                                        treeIDs: included.map(\.persistentModelID))
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func markExported(_ package: ExportPackage) {
        let ids = Set(package.treeIDs)
        for tree in trees where ids.contains(tree.persistentModelID) {
            tree.markExported(at: package.exportDate)
        }
        lastExportDate = package.exportDate.timeIntervalSince1970
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        ExportView()
    }
    .modelContainer(ModelContainerFactory.makePreview())
}
