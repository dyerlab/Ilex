//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SettingsView.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Collector, GPS, tree-numbering and export settings.
struct SettingsView: View {
    /// Range offered for the number of GPS readings to average.
    private static let readingsRange = 5...60
    /// Step for the GPS readings stepper.
    private static let readingsStep = 5

    @Query private var trees: [Tree]
    @AppStorage(SettingsKey.collector) private var collector = ""
    @State private var collectorID = CollectorIdentity.current()
    @AppStorage(SettingsKey.keepCardPhotos) private var keepCardPhotos = true
    @AppStorage(SettingsKey.targetReadings) private var targetReadings = LocationCapture.defaultTargetReadings
    @AppStorage(SettingsKey.nextTreeNumber) private var storedNextTreeNumber = 0
    @AppStorage(SettingsKey.lastExportDate) private var lastExportDate = 0.0
    @AppStorage(SettingsKey.landCoverEnabled) private var landCoverEnabled = true
    @AppStorage(SettingsKey.landCoverRadius) private var landCoverRadius = LandCoverService.defaultRadius
    @Environment(\.modelContext) private var modelContext
    @State private var isChoosingImport = false
    @State private var isImporting = false
    @State private var importMessage: String?

    // MARK: - Body

    var body: some View {
        Form {
            Section {
                TextField("Name or initials", text: $collector)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
            } header: {
                Text("Collector")
            } footer: {
                Text("Stamped on each new tree and used in export file names. Existing trees keep their collector.")
            }
            Section {
                LabeledContent("Collector ID") {
                    Text(collectorID)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                }
                Button("Copy Collector ID", systemImage: "doc.on.doc") {
                    UIPasteboard.general.string = collectorID
                }
            } footer: {
                Text("""
                    Identifies you on every tree and leaf label, even if someone else uses the same initials. \
                    It contains nothing personal. Send it to the project lead so your data can be matched to you.
                    """)
            }
            Section {
                Stepper(value: $targetReadings, in: Self.readingsRange, step: Self.readingsStep) {
                    LabeledContent("Readings to average", value: targetReadings, format: .number)
                }
            } header: {
                Text("GPS")
            } footer: {
                Text("""
                    A new tree's position saves itself after this many readings better than \
                    \(Int(LocationCapture.maximumAccuracy)) m, about one per second.
                    """)
            }
            Section {
                CountField(title: "Next tree number", value: nextTreeNumber)
            } header: {
                Text("Tree Numbers")
            } footer: {
                if TreeNumbering.mayDuplicate(next: nextTreeNumber.wrappedValue, existing: existingNumbers) {
                    Text("""
                        Trees up to number \(existingNumbers.max() ?? 0) already exist. \
                        New trees may repeat their numbers.
                        """)
                        .foregroundStyle(.red)
                } else {
                    Text("Numbers count up on this phone only.")
                }
            }
            Section {
                Toggle("Keep card photos", isOn: $keepCardPhotos)
            } header: {
                Text("Leaf Photos")
            } footer: {
                Text("""
                    Each leaf keeps its own cut-out either way. Keeping the whole card photo lets leaves be \
                    cut out again later with better methods, at a few megabytes per photo. Photos that \
                    couldn't be processed are always kept.
                    """)
            }
            Section {
                Toggle("Look up land cover", isOn: $landCoverEnabled)
                if landCoverEnabled {
                    Picker("Radius around each tree", selection: $landCoverRadius) {
                        ForEach(LandCoverService.radiusOptions, id: \.self) { radius in
                            Text("\(Int(radius)) m").tag(radius)
                        }
                    }
                    Button("Clear Saved Land Cover", systemImage: "arrow.counterclockwise") {
                        Task { await LandCoverService.shared.clearCache() }
                    }
                }
            } header: {
                Text("Land Cover")
            } footer: {
                Text("""
                    Shows \(LandCoverService.product) land cover around located trees on the tree page and in \
                    Explore. Tree positions are sent to the USGS land-cover service. Results are kept on this \
                    phone only and can be looked up again at any time.
                    """)
            }
            Section {
                NavigationLink(value: AppRoute.export) {
                    Label("Export Trees", systemImage: "square.and.arrow.up")
                }
                if isImporting {
                    ProgressView("Importing…")
                } else {
                    Button("Import Trees…", systemImage: "square.and.arrow.down") {
                        isChoosingImport = true
                    }
                }
                LabeledContent("Last export") {
                    if lastExportDate > 0 {
                        Text(Date(timeIntervalSince1970: lastExportDate), format: .dateTime)
                    } else {
                        Text("Never")
                    }
                }
            } header: {
                Text("Data")
            } footer: {
                Text("""
                    Import reads an Ilex export zip, from this phone or a colleague's. Trees already on \
                    this phone are left as they are.
                    """)
            }
            Section("About") {
                LabeledContent("Trees on this phone", value: trees.count, format: .number)
                LabeledContent("Version", value: Bundle.main.appVersion)
            }
        }
        .navigationTitle("Settings")
        .fileImporter(isPresented: $isChoosingImport, allowedContentTypes: [.zip]) { result in
            guard case .success(let url) = result else { return }
            Task { await importExport(at: url) }
        }
        .alert("Import", isPresented: Binding(get: { importMessage != nil },
                                              set: { if !$0 { importMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(importMessage ?? "")
        }
    }

    // MARK: - Import

    private func importExport(at url: URL) async {
        isImporting = true
        defer { isImporting = false }
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url, options: .mappedIfSafe)
            let contents = try await ExportContents.read(data)
            importMessage = try ExportImporter.apply(contents, to: modelContext).message
        } catch {
            importMessage = error.localizedDescription
        }
    }

    // MARK: - Helpers

    private var existingNumbers: [Int] {
        trees.map(\.treeNumber)
    }

    /// Shows the effective next number even before the counter has been stored.
    private var nextTreeNumber: Binding<Int> {
        Binding(get: { TreeNumbering.next(stored: storedNextTreeNumber, existing: existingNumbers) },
                set: { storedNextTreeNumber = max($0, 1) })
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        SettingsView()
    }
    .modelContainer(ModelContainerFactory.makePreview())
}
