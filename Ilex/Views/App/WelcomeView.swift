//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  WelcomeView.swift
//  Ilex
//
//  Shown once per phone, before the first tree: the collector's initials (which
//  prefix tree labels and export names), their collector ID (which stamps every
//  tree and label so exports from several phones can be merged), and the
//  location permission, asked here with its reason rather than mid-capture.
//  Everything here can be changed later in Settings.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreLocation
import SwiftUI

/// First-launch setup: initials, collector ID and location permission.
struct WelcomeView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.collector) private var collector = ""
    @State private var collectorID = CollectorIdentity.current()
    @State private var locationManager = CLLocationManager()
    @State private var locationStatus = CLAuthorizationStatus.notDetermined
    @FocusState private var isEditingInitials: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Constants.welcomeSpacing) {
                    header
                    initialsSection
                    locationSection
                }
                .padding()
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                Button {
                    dismiss()
                } label: {
                    Text("Start Sampling")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .disabled(collector.trimmingCharacters(in: .whitespaces).isEmpty)
                .padding()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Skip") { dismiss() }
                }
            }
        }
        .interactiveDismissDisabled()
        .onAppear { locationStatus = locationManager.authorizationStatus }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            locationStatus = locationManager.authorizationStatus
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "leaf.fill")
                .font(.system(size: Constants.welcomeSymbolSize))
                .foregroundStyle(.green.gradient)
                .accessibilityHidden(true)
            Text("Welcome to Ilex")
                .font(.largeTitle.bold())
            Text("Record holly trees, photograph their leaves on the card, and label the damage you see.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
    }

    private var initialsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Your initials")
                .font(.headline)
            TextField("e.g. RD", text: $collector)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
                .focused($isEditingInitials)
                .submitLabel(.done)
            Text("New trees are labelled with them, as in \(Self.exampleLabel(collector)), and so are your exports.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            LabeledContent("Collector ID") {
                Text(collectorID.prefix(8) + "…")
                    .font(.caption.monospaced())
            }
            .font(.footnote)
            .padding(.top, 4)
            Text("Made for this phone. It is stamped on every tree and label so exports from several phones combine cleanly.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Location")
                .font(.headline)
            Text("Ilex averages GPS readings at each tree to place it on the map. Positions stay on this phone until you export them.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            switch locationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                Label("Location allowed", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            case .denied, .restricted:
                Label("Location is off for Ilex. Turn it on in the Settings app to record positions.",
                      systemImage: "location.slash")
                    .foregroundStyle(.orange)
                    .font(.footnote)
            default:
                Button("Allow Location", systemImage: "location") {
                    locationManager.requestWhenInUseAuthorization()
                }
                .buttonStyle(.glass)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task {
            // The permission sheet doesn't deactivate the app on every OS version; poll briefly instead.
            while !Task.isCancelled {
                locationStatus = locationManager.authorizationStatus
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    // MARK: - Helpers

    /// The label the next tree would get with these initials, e.g. "RD-1".
    static func exampleLabel(_ initials: String) -> String {
        let trimmed = initials.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? "RD-1" : "\(trimmed)-1"
    }
}

#Preview {
    WelcomeView()
}
