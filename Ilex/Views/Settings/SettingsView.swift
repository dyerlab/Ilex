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
            Section("Export") {
                LabeledContent("Last export") {
                    if lastExportDate > 0 {
                        Text(Date(timeIntervalSince1970: lastExportDate), format: .dateTime)
                    } else {
                        Text("Never")
                    }
                }
            }
            Section("About") {
                LabeledContent("Trees on this phone", value: trees.count, format: .number)
                LabeledContent("Version", value: Bundle.main.appVersion)
            }
        }
        .navigationTitle("Settings")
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
