//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExploreView.swift
//  Ilex
//
//  A quick look at the project's data for students in the field: herbivory per
//  tree by sex, herbivory along a land-cover gradient, the land cover around
//  each tree, and where each sex grows. Every point is one tree. Land cover comes
//  from the cache or the land-cover service and is never stored with the trees;
//  the real analysis is done in R from the export.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZenCore
import SwiftData
import SwiftUI

/// Charts of herbivory, sex and land cover across all trees.
struct ExploreView: View {
    @Query(sort: \Tree.treeNumber) private var trees: [Tree]
    @AppStorage(SettingsKey.landCoverEnabled) private var landCoverEnabled = true
    @AppStorage(SettingsKey.landCoverRadius) private var radius = LandCoverService.defaultRadius
    @State private var gradient = HabitatGradient.forest
    @State private var landCover: [UUID: LandCoverComposition] = [:]
    @State private var fetchProgress: (done: Int, total: Int)?
    @State private var failures = 0
    @State private var lastError: String?

    /// Trees fetched at once.
    private static let concurrentFetches = 4

    var body: some View {
        let data = trees.map { TreeDatum(tree: $0, landCover: landCover[$0.id]) }
        let scored = data.filter { $0.herbivory != nil }
        List {
            if scored.isEmpty {
                ContentUnavailableView("No Labelled Leaves Yet", systemImage: "chart.xyaxis.line",
                                       description: Text("Charts appear once leaves have been labelled."))
            } else {
                Section {
                    SexStripChart(data: scored, value: { $0.herbivory }, axisTitle: "Leaves with herbivory")
                } header: {
                    Text("Herbivory by Sex")
                } footer: {
                    Text("Each dot is one tree: the share of its labelled leaves with herbivory. Bars mark the mean.")
                }
            }
            if landCoverEnabled {
                landCoverSections(data: data, scored: scored)
            }
        }
        .navigationTitle("Explore")
        .task(id: radius) {
            await loadCached()
        }
    }

    // MARK: - Land cover

    @ViewBuilder
    private func landCoverSections(data: [TreeDatum], scored: [TreeDatum]) -> some View {
        let located = trees.filter(\.hasLocation)
        Section {
            LabeledContent("Trees with land cover", value: "\(landCover.count) of \(located.count)")
            if let fetchProgress {
                ProgressView(value: Double(fetchProgress.done), total: Double(max(fetchProgress.total, 1))) {
                    Text("Looking up \(fetchProgress.done) of \(fetchProgress.total)…")
                }
            } else if landCover.count < located.count {
                Button("Look Up Land Cover", systemImage: "square.3.layers.3d.down.right") {
                    Task { await fetchMissing(located) }
                }
            }
            if let lastError, failures > 0 {
                Text("\(failures) trees failed: \(lastError)")
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
            Picker("Gradient", selection: $gradient) {
                ForEach(HabitatGradient.allCases) { gradient in
                    Text(gradient.title).tag(gradient)
                }
            }
        } header: {
            Text("Land Cover within \(Int(radius)) m")
        } footer: {
            Text("""
                \(LandCoverService.product), 30 m cells, from USGS. Tree positions are sent to the USGS \
                land-cover service; results are kept on this phone only until the system clears space.
                """)
        }
        let withCover = scored.filter { $0.landCover != nil }
        if !withCover.isEmpty {
            Section {
                GradientScatterChart(data: withCover, gradient: gradient)
            } header: {
                Text("Herbivory vs \(gradient.title)")
            } footer: {
                Text("Lines are least-squares fits for each sex with 3 or more trees: a first look, not a test.")
            }
        }
        let allCover = data.filter { $0.landCover != nil }
        if !allCover.isEmpty {
            Section {
                SexStripChart(data: allCover, value: { $0.share(of: gradient) },
                              axisTitle: String(localized: "\(gradient.title) within \(Int(radius)) m"))
            } header: {
                Text("\(gradient.title) Around Each Sex")
            }
            Section {
                TreeCompositionChart(data: allCover, gradient: gradient)
            } header: {
                Text("Land Cover Around Each Tree")
            } footer: {
                Text("Sorted by \(gradient.title.lowercased()).")
            }
        }
    }

    private func loadCached() async {
        let service = LandCoverService.shared
        var found: [UUID: LandCoverComposition] = [:]
        for tree in trees where tree.hasLocation {
            if let hit = await service.cached(latitude: tree.latitude, longitude: tree.longitude, radius: radius) {
                found[tree.id] = hit
            }
        }
        landCover = found
    }

    private func fetchMissing(_ located: [Tree]) async {
        let missing = located.filter { landCover[$0.id] == nil }
            .map { (id: $0.id, latitude: $0.latitude, longitude: $0.longitude) }
        let radius = radius
        failures = 0
        lastError = nil
        fetchProgress = (0, missing.count)
        defer { fetchProgress = nil }
        await withTaskGroup(of: (UUID, Result<LandCoverComposition, any Error>).self) { group in
            var next = 0
            func addNext() {
                guard next < missing.count else { return }
                let tree = missing[next]
                next += 1
                group.addTask {
                    do {
                        return (tree.id, .success(try await LandCoverService.shared.composition(
                            latitude: tree.latitude, longitude: tree.longitude, radius: radius)))
                    } catch {
                        return (tree.id, .failure(error))
                    }
                }
            }
            for _ in 0..<Self.concurrentFetches { addNext() }
            for await (id, result) in group {
                switch result {
                case .success(let composition): landCover[id] = composition
                case .failure(let error):
                    failures += 1
                    lastError = error.localizedDescription
                }
                fetchProgress?.done += 1
                addNext()
            }
        }
    }
}

// MARK: - Charts

/// One dot per tree for each sex, with the sex's mean marked.
private struct SexStripChart: View {
    @ScaledMetric private var height = Constants.exploreChartHeight
    let data: [TreeDatum]
    let value: (TreeDatum) -> Double?
    let axisTitle: String

    var body: some View {
        StripPlot(TreeDatum.stripTable(data, value: value),
                  yLabel: axisTitle,
                  groupColors: TreeDatum.sexColors,
                  yDomain: 0...1,
                  formatYAxis: Self.percent)
            .frame(height: height)
            .padding(.vertical, Constants.rowLineSpacing)
    }

    static func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(0)))
    }
}

/// Tree herbivory against a gradient, coloured by sex, with a fitted line per sex.
private struct GradientScatterChart: View {
    @ScaledMetric private var height = Constants.exploreChartHeight
    let data: [TreeDatum]
    let gradient: HabitatGradient

    var body: some View {
        ScatterPlot(TreeDatum.scatterTable(data, gradient: gradient),
                    xLabel: String(localized: "\(gradient.title) around the tree"),
                    yLabel: String(localized: "Leaves with herbivory"),
                    style: .compact,
                    seriesColors: TreeDatum.sexColors,
                    showsFitLines: true,
                    xDomain: 0...1,
                    yDomain: 0...1,
                    formatXAxis: SexStripChart.percent,
                    formatYAxis: SexStripChart.percent)
            .frame(height: height)
            .padding(.vertical, Constants.rowLineSpacing)
    }
}

/// A 100% land-cover bar per tree, sorted by the gradient, with a legend of the classes present.
private struct TreeCompositionChart: View {
    @ScaledMetric private var barHeight = Constants.exploreRowHeight
    let data: [TreeDatum]
    let gradient: HabitatGradient

    var body: some View {
        let bars = data
            .sorted { ($0.share(of: gradient) ?? 0) > ($1.share(of: gradient) ?? 0) }
            .compactMap { datum in datum.landCover.map { (name: datum.label, composition: $0) } }
        StackedBarPlot(LandCoverComposition.barsTable(bars),
                       seriesColors: LandCoverClass.colorsByName,
                       showsLegend: true,
                       cornerRadius: 3,
                       barHeight: barHeight)
            .padding(.vertical, Constants.rowLineSpacing)
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        ExploreView()
    }
    .modelContainer(ModelContainerFactory.makePreview())
}
