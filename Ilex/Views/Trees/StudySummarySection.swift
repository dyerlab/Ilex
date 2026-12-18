//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  StudySummarySection.swift
//  Ilex
//
//  The top of the tree list: herbivory across every listed tree, then one bar per
//  sex. Shares are of labelled leaves pooled across trees (a tree with 40 leaves
//  counts more than one with 5); the leaf and tree counts under each bar say how
//  much each share rests on. Each bar is stacked by category, 100% wide, so the
//  sexes compare by make-up as well as by overall damage.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftData
import SwiftUI

/// Herbivory across a set of trees, overall and by sex.
struct StudySummarySection: View {
    let trees: [Tree]

    var body: some View {
        let overall = HerbivorySummary(leaves: trees.flatMap(\.allLeaves))
        if overall.labelledLeaves == 0, !trees.isEmpty {
            Section {
                NavigationLink(value: AppRoute.explore) {
                    Label("Explore Data", systemImage: "chart.xyaxis.line")
                }
            }
        }
        if overall.labelledLeaves > 0 {
            Section {
                overview(overall)
                ForEach(groupsBySex) { group in
                    SexHerbivoryRow(group: group)
                }
                NavigationLink(value: AppRoute.explore) {
                    Label("Explore Data", systemImage: "chart.xyaxis.line")
                }
            } header: {
                Text("Herbivory")
            } footer: {
                HerbivoryLegend(summary: overall)
                    .padding(.top, Constants.rowLineSpacing)
            }
        }
    }

    private func overview(_ summary: HerbivorySummary) -> some View {
        HStack(spacing: Constants.labelGroupSpacing) {
            HerbivoryDonut(summary: summary, size: Constants.studyDonutSize, showsValue: false)
            VStack(alignment: .leading, spacing: Constants.rowLineSpacing) {
                Text(summary.damagedFraction ?? 0, format: .percent.precision(.fractionLength(0)))
                    .font(.largeTitle.bold().monospacedDigit())
                Text("of labelled leaves have herbivory")
                    .font(.subheadline)
                Text(Self.leavesOnTrees(summary.labelledLeaves, treesWithLabels(trees)))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, Constants.rowLineSpacing)
        .accessibilityElement(children: .combine)
    }

    /// Trees grouped by sex (female, male, unknown), skipping groups with no labelled leaves.
    private var groupsBySex: [SexGroup] {
        let sexes: [TreeSex?] = [.female, .male, nil]
        return sexes.compactMap { sex in
            let members = trees.filter { $0.sex == sex }
            let summary = HerbivorySummary(leaves: members.flatMap(\.allLeaves))
            guard summary.labelledLeaves > 0 else { return nil }
            return SexGroup(sex: sex, summary: summary, trees: treesWithLabels(members))
        }
    }

    /// "9 leaves on 2 trees", with singular forms for 1.
    static func leavesOnTrees(_ leaves: Int, _ trees: Int) -> LocalizedStringResource {
        "^[\(leaves) leaf](inflect: true) on ^[\(trees) tree](inflect: true)"
    }

    private func treesWithLabels(_ trees: [Tree]) -> Int {
        trees.filter { $0.labelledLeafCount > 0 }.count
    }
}

/// The trees of one sex and their herbivory.
struct SexGroup: Identifiable {
    let sex: TreeSex?
    let summary: HerbivorySummary
    /// Trees of this sex with labelled leaves.
    let trees: Int

    var id: String { sex?.rawValue ?? "unknown" }
}

/// One sex: its share with herbivory and a 100% bar of its categories.
private struct SexHerbivoryRow: View {
    @ScaledMetric private var barHeight = Constants.sexBarHeight
    let group: SexGroup

    var body: some View {
        let key = MapMarkerStyle.key(for: group.sex)
        VStack(alignment: .leading, spacing: Constants.rowLineSpacing) {
            HStack {
                Text(key.symbol)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, Constants.categoryBadgePadding)
                    .background(key.color, in: .capsule)
                Text(key.title)
                    .font(.headline)
                Spacer()
                Text(group.summary.damagedFraction ?? 0, format: .percent.precision(.fractionLength(0)))
                    .font(.title3.bold().monospacedDigit())
            }
            Chart(group.summary.slices) { slice in
                BarMark(x: .value("Leaves", slice.leaves), stacking: .normalized)
                    .foregroundStyle(slice.category.color)
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .clipShape(.rect(cornerRadius: Constants.thumbnailCornerRadius))
            .frame(height: barHeight)
            Text(StudySummarySection.leavesOnTrees(group.summary.labelledLeaves, group.trees))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, Constants.rowLineSpacing)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(key.title))
        .accessibilityValue(Text("""
            \((group.summary.damagedFraction ?? 0).formatted(.percent.precision(.fractionLength(0)))) with herbivory, \
            \(HerbivorySummarySection.spokenSummary(group.summary)), \
            \(String(localized: StudySummarySection.leavesOnTrees(group.summary.labelledLeaves, group.trees)))
            """))
    }
}

// MARK: - Previews

#Preview {
    let container = ModelContainerFactory.makePreview()
    NavigationStack {
        TreeListView()
    }
    .modelContainer(container)
}
