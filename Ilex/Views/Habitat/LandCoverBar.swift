//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LandCoverBar.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftData
import SwiftUI

/// A 100% bar of a composition's classes in NLCD colours.
struct LandCoverBar: View {
    @ScaledMetric private var height: CGFloat
    let composition: LandCoverComposition

    /// Creates a bar.
    ///
    /// - Parameters:
    ///   - composition: The land cover to draw.
    ///   - height: Bar height before Dynamic Type scaling.
    init(composition: LandCoverComposition, height: CGFloat = Constants.sexBarHeight) {
        self.composition = composition
        _height = ScaledMetric(wrappedValue: height)
    }

    var body: some View {
        Chart(composition.classesByShare, id: \.landCover.code) { item in
            BarMark(x: .value("Share", item.fraction), stacking: .normalized)
                .foregroundStyle(item.landCover.color)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
        .clipShape(.rect(cornerRadius: Constants.thumbnailCornerRadius))
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Land cover"))
        .accessibilityValue(Text(composition.classesByShare.prefix(3)
            .map { "\($0.landCover.name) \($0.fraction.formatted(.percent.precision(.fractionLength(0))))" }
            .joined(separator: ", ")))
    }
}

/// The tree page's land-cover section: the circle's make-up, fetched on demand.
struct TreeLandCoverSection: View {
    @AppStorage(SettingsKey.landCoverEnabled) private var isEnabled = true
    @AppStorage(SettingsKey.landCoverRadius) private var radius = LandCoverService.defaultRadius
    let tree: Tree
    @State private var composition: LandCoverComposition?
    @State private var errorMessage: String?
    @State private var isLoading = false

    var body: some View {
        if isEnabled, tree.hasLocation {
            Section {
                if let composition {
                    LandCoverBar(composition: composition)
                        .padding(.vertical, Constants.rowLineSpacing)
                    ForEach(composition.classesByShare.filter { $0.fraction >= 0.05 }, id: \.landCover.code) { item in
                        LabeledContent {
                            Text(item.fraction, format: .percent.precision(.fractionLength(0)))
                                .monospacedDigit()
                        } label: {
                            Label {
                                Text(item.landCover.name)
                            } icon: {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(item.landCover.color)
                                    .frame(width: Constants.mapLegendSwatch * 1.4,
                                           height: Constants.mapLegendSwatch * 1.4)
                            }
                        }
                    }
                } else if isLoading {
                    ProgressView("Looking up land cover…")
                } else {
                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(.secondary)
                    }
                    Button("Look Up Land Cover", systemImage: "square.3.layers.3d.down.right") {
                        Task { await load(fetching: true) }
                    }
                }
            } header: {
                Text("Land Cover within \(Int(radius)) m")
            } footer: {
                if let composition {
                    Text("\(composition.product), 30 m cells. Classes under 5% not listed.")
                }
            }
            .task(id: "\(tree.latitude),\(tree.longitude),\(radius)") {
                await load(fetching: true)
            }
        }
    }

    private func load(fetching: Bool) async {
        errorMessage = nil
        let service = LandCoverService.shared
        if let hit = await service.cached(latitude: tree.latitude, longitude: tree.longitude, radius: radius) {
            composition = hit
            return
        }
        composition = nil
        guard fetching else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            composition = try await service.composition(latitude: tree.latitude, longitude: tree.longitude,
                                                        radius: radius)
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
