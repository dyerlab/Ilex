//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HerbivorySummaryView.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZenCore
import SwiftData
import SwiftUI

/// A form section with a pie of labelled leaves by herbivory category and a line of totals.
struct HerbivorySummarySection: View {
    @ScaledMetric private var chartHeight = Constants.summaryChartHeight
    let leaves: [Leaf]

    var body: some View {
        let summary = HerbivorySummary(leaves: leaves)
        if summary.labelledLeaves > 0 {
            Section {
                PiePlot(Self.table(for: summary),
                        innerRadius: 0.45,
                        showLegend: true,
                        showValues: true,
                        valueFormat: "%.0f",
                        colors: summary.colorsByTitle)
                    .frame(height: chartHeight)
                    .padding(.vertical, Constants.summaryChartPadding)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("Herbivory"))
                    .accessibilityValue(Text(Self.spokenSummary(summary)))
            } header: {
                Text("Herbivory")
            } footer: {
                Text(Self.totalsLine(summary))
            }
        }
    }

    /// The slices as a PresentationZen table: leaf counts on `y`, category titles on `x` and `label`.
    static func table(for summary: HerbivorySummary) -> DataTable {
        let titles = summary.slices.map(\.category.title)
        return DataTable(numbers: ["leaves": summary.slices.map { Double($0.leaves) }],
                         strings: ["category": titles],
                         roles: [.x: "category", .y: "leaves", .label: "category"])
    }

    /// "8 of 10 leaves labelled · 63% with herbivory · Leaf mine 5 · Opened mine 1".
    static func totalsLine(_ summary: HerbivorySummary) -> String {
        var parts = [String(localized: """
            \(summary.labelledLeaves) of \(summary.labelledLeaves + summary.unlabelledLeaves) leaves labelled
            """)]
        if let fraction = summary.damagedFraction {
            parts.append(String(localized: "\(fraction.formatted(.percent.precision(.fractionLength(0)))) with herbivory"))
        }
        parts += summary.countTotals.filter { $0.total > 0 }.map { "\($0.title) \($0.total)" }
        return parts.joined(separator: " · ")
    }

    /// The slices read out, e.g. "No herbivory 4, Leaf mine 3, Chewing 1".
    static func spokenSummary(_ summary: HerbivorySummary) -> String {
        summary.slices.map { "\($0.category.title) \($0.leaves)" }.joined(separator: ", ")
    }
}

/// Colour key for a summary: a swatch, name and leaf count per category, wrapping as needed.
struct HerbivoryLegend: View {
    let summary: HerbivorySummary

    var body: some View {
        WrappingHStack(alignment: .leading,
                       horizontalSpacing: Constants.heroLegendSpacing,
                       verticalSpacing: Constants.rowLineSpacing) {
            ForEach(summary.slices) { slice in
                HStack(spacing: Constants.categoryIconSpacing) {
                    Circle()
                        .fill(slice.category.color)
                        .frame(width: Constants.mapLegendSwatch, height: Constants.mapLegendSwatch)
                    Text("\(slice.category.title) \(slice.leaves)")
                }
            }
        }
    }
}

// MARK: - Previews

#Preview {
    let container = ModelContainerFactory.makePreview()
    Form {
        HerbivorySummarySection(leaves: Tree.previewSample(in: container).allLeaves)
    }
    .modelContainer(container)
}
