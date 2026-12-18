//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeLocationSection.swift
//  Ilex
//
//  Shows the background GPS capture in place, so data entry never waits on it.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI
import UIKit

/// The Location section of the tree form: saved position, live capture progress and capture controls.
struct TreeLocationSection: View {
    @Environment(\.openURL) private var openURL
    @AppStorage(SettingsKey.targetReadings) private var targetReadings = LocationCapture.defaultTargetReadings
    let tree: Tree
    let capture: LocationCapture

    var body: some View {
        Section {
            status
            if tree.hasLocation {
                savedPosition
            }
        } header: {
            Text("Location")
        } footer: {
            if capture.isCapturing {
                Text("Keep the phone near the tree while you enter data. The position saves itself when done.")
            }
        }
    }

    // MARK: - Parts

    @ViewBuilder
    private var status: some View {
        switch capture.phase {
        case .idle, .finished(.some):
            Button(tree.hasLocation ? "Re-capture Location" : "Capture Location", systemImage: "location") {
                capture.start(targetReadings: targetReadings)
            }
        case .waitingForPermission:
            Label("Waiting for location permission…", systemImage: "location")
                .foregroundStyle(.secondary)
        case .denied:
            settingsPrompt("Location access is off. Allow it in Settings to record tree positions.")
        case .preciseLocationOff:
            settingsPrompt("Precise Location is off. Turn it on in Settings; approximate positions are kilometres out.")
        case .capturing:
            capturingProgress
        case .finished(.none):
            VStack(alignment: .leading, spacing: Constants.rowLineSpacing) {
                Text("No reading was better than \(Int(LocationCapture.maximumAccuracy)) m.")
                Text("Move away from buildings or dense canopy.")
                    .foregroundStyle(.secondary)
            }
            Button("Try Again", systemImage: "arrow.counterclockwise") {
                capture.start(targetReadings: targetReadings)
            }
        }
    }

    private var capturingProgress: some View {
        VStack(alignment: .leading, spacing: Constants.rowLineSpacing) {
            ProgressView(value: Double(capture.usableReadingCount), total: Double(capture.targetReadings)) {
                Text("Locating… \(capture.usableReadingCount) of \(capture.targetReadings) readings")
            } currentValueLabel: {
                Text("Accuracy \(metres(capture.latestAccuracy)) · spread \(metres(capture.currentAverage?.spread))")
                    .monospacedDigit()
            }
            Button("Finish Now", systemImage: "checkmark") {
                if let position = capture.finish() {
                    tree.apply(position)
                }
            }
            .disabled(capture.usableReadingCount == 0)
        }
    }

    @ViewBuilder
    private var savedPosition: some View {
        LabeledContent("Latitude", value: tree.latitude, format: .number.precision(.fractionLength(6)))
        LabeledContent("Longitude", value: tree.longitude, format: .number.precision(.fractionLength(6)))
        LabeledContent("Accuracy (m)", value: tree.horizontalAccuracy, format: .number.precision(.fractionLength(1)))
        LabeledContent("Spread (m)", value: tree.positionSpread, format: .number.precision(.fractionLength(1)))
        LabeledContent("Readings", value: tree.sampleCountGPS, format: .number)
    }

    private func settingsPrompt(_ message: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: Constants.rowLineSpacing) {
            Text(message)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
        }
    }

    private func metres(_ value: Double?) -> String {
        guard let value, value >= 0 else { return "—" }
        return String(localized: "\(value.formatted(.number.precision(.fractionLength(1)))) m")
    }
}

// MARK: - Previews

#Preview("Saved Position") {
    let container = ModelContainerFactory.makePreview()
    Form {
        TreeLocationSection(tree: Tree.previewSample(in: container), capture: LocationCapture())
    }
    .modelContainer(container)
}

#Preview("No Position Yet") {
    Form {
        TreeLocationSection(tree: Tree(treeNumber: 4), capture: LocationCapture())
    }
    .modelContainer(ModelContainerFactory.makeInMemory())
}
