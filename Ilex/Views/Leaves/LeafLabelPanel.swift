//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LeafLabelPanel.swift
//  Ilex
//
//  The buttons come from the leaf's protocol, one block per label group. Presence
//  labels sit in a grid that adds rows as the width or text size demands; count
//  labels get a full row with a − button, and tapping the label adds one.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// The label buttons for one leaf, grouped as the protocol describes.
struct LeafLabelPanel: View {
    @Environment(\.modelContext) private var modelContext
    @ScaledMetric(relativeTo: .caption) private var minimumButtonWidth = Constants.categoryButtonMinimumWidth
    @ScaledMetric(relativeTo: .caption) private var decrementWidth = Constants.countDecrementWidth
    let leaf: Leaf
    let collectorID: String?

    /// Protocols with at most this many labels get one row of icons instead of titled groups.
    nonisolated static let compactLabelLimit = 6

    var body: some View {
        let samplingProtocol = leaf.samplingProtocol
        Group {
            if samplingProtocol.labels.count <= Self.compactLabelLimit {
                compactRow(samplingProtocol)
            } else {
                VStack(alignment: .leading, spacing: Constants.labelGroupSpacing) {
                    ForEach(samplingProtocol.labelGroups) { group in
                        groupView(group, labels: samplingProtocol.labels(in: group.key))
                    }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: leaf.labelCode)
    }

    // MARK: - Compact row

    /// Every label as an icon in one row; a count label adds one per tap and removes one from its menu.
    private func compactRow(_ samplingProtocol: SamplingProtocol) -> some View {
        let tints = Dictionary(samplingProtocol.labelGroups.map { ($0.key, $0.role.tint) },
                               uniquingKeysWith: { first, _ in first })
        return VStack(spacing: Constants.categoryButtonSpacing) {
            HStack(spacing: Constants.categoryButtonSpacing) {
                ForEach(samplingProtocol.labels) { label in
                    let tint = tints[label.group] ?? .accentColor
                    switch label.kind {
                    case .count: compactCountButton(label, tint: tint)
                    case .presence: compactPresenceButton(label, tint: tint)
                    }
                }
            }
            Text(selectionSummary(samplingProtocol))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
        }
    }

    private func compactPresenceButton(_ label: LabelSpec, tint: Color) -> some View {
        LeafCategoryButton(title: label.title, systemImage: label.systemImage, isOn: leaf.has(label), tint: tint,
                           showsTitle: false) {
            leaf.toggle(label, by: collectorID, in: modelContext)
        }
        .accessibilityHint(Text(verbatim: label.detail ?? ""))
    }

    private func compactCountButton(_ label: LabelSpec, tint: Color) -> some View {
        let count = leaf.count(label)
        return LeafCategoryButton(title: label.title, systemImage: label.systemImage, isOn: count > 0, tint: tint,
                                  badge: "\(count)", showsTitle: false) {
            leaf.setCount(label, to: count + 1, by: collectorID, in: modelContext)
        }
        .contextMenu {
            Button("Remove One", systemImage: "minus") {
                leaf.setCount(label, to: count - 1, by: collectorID, in: modelContext)
            }
            .disabled(count == 0)
            Button("Clear \(label.title)", systemImage: "xmark", role: .destructive) {
                leaf.setCount(label, to: 0, by: collectorID, in: modelContext)
            }
            .disabled(count == 0)
        }
        .accessibilityValue(Text("\(count)"))
        .accessibilityHint(Text("Adds one"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: leaf.setCount(label, to: count + 1, by: collectorID, in: modelContext)
            case .decrement: leaf.setCount(label, to: count - 1, by: collectorID, in: modelContext)
            @unknown default: break
            }
        }
    }

    /// What is set, e.g. "Miner 2 · Chewing", or how to use the row when nothing is.
    private func selectionSummary(_ samplingProtocol: SamplingProtocol) -> String {
        let parts = samplingProtocol.labels.compactMap { label -> String? in
            switch label.kind {
            case .count:
                let count = leaf.count(label)
                return count > 0 ? "\(label.title) \(count)" : nil
            case .presence:
                return leaf.has(label) ? label.title : nil
            }
        }
        return parts.isEmpty ? String(localized: "Tap to label. Tap a mine again to count it; hold to remove one.")
            : parts.joined(separator: " · ")
    }

    // MARK: - Groups

    @ViewBuilder
    private func groupView(_ group: LabelGroupSpec, labels: [LabelSpec]) -> some View {
        if !labels.isEmpty {
            VStack(alignment: .leading, spacing: Constants.categoryButtonSpacing) {
                Text(group.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .accessibilityAddTraits(.isHeader)
                ForEach(labels.filter { $0.kind == .count }) { label in
                    countRow(label, tint: group.role.tint)
                }
                let presence = labels.filter { $0.kind == .presence }
                if !presence.isEmpty {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumButtonWidth),
                                                 spacing: Constants.categoryButtonSpacing)],
                              spacing: Constants.categoryButtonSpacing) {
                        ForEach(presence) { label in
                            presenceButton(label, tint: group.role.tint)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Buttons

    private func presenceButton(_ label: LabelSpec, tint: Color) -> some View {
        LeafCategoryButton(title: label.title,
                           systemImage: label.systemImage,
                           isOn: leaf.has(label),
                           tint: tint) {
            leaf.toggle(label, by: collectorID, in: modelContext)
        }
        .accessibilityHint(Text(verbatim: label.detail ?? ""))
    }

    private func countRow(_ label: LabelSpec, tint: Color) -> some View {
        let count = leaf.count(label)
        return HStack(spacing: Constants.categoryButtonSpacing) {
            Button {
                leaf.setCount(label, to: count - 1, by: collectorID, in: modelContext)
            } label: {
                Image(systemName: "minus")
                    .font(.title3)
                    .frame(maxHeight: .infinity)
            }
            .buttonStyle(.glass)
            .frame(width: decrementWidth)
            .disabled(count == 0)
            .accessibilityLabel(Text("Remove one \(label.title)"))
            LeafCategoryButton(title: label.title,
                               systemImage: label.systemImage,
                               isOn: count > 0,
                               tint: tint,
                               badge: "\(count)") {
                leaf.setCount(label, to: count + 1, by: collectorID, in: modelContext)
            }
            .accessibilityValue(Text("\(count)"))
            .accessibilityHint(Text("Adds one"))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: leaf.setCount(label, to: count + 1, by: collectorID, in: modelContext)
                case .decrement: leaf.setCount(label, to: count - 1, by: collectorID, in: modelContext)
                @unknown default: break
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Previews

#Preview("iPhone Width") {
    let container = ModelContainerFactory.makePreview()
    ScrollView {
        if let leaf = Tree.previewSample(in: container).allLeaves.dropFirst().first {
            LeafLabelPanel(leaf: leaf, collectorID: nil)
                .padding()
        }
    }
    .modelContainer(container)
}

#Preview("Narrow Window") {
    let container = ModelContainerFactory.makePreview()
    ScrollView {
        if let leaf = Tree.previewSample(in: container).allLeaves.last {
            LeafLabelPanel(leaf: leaf, collectorID: nil)
                .frame(width: 300)
                .padding()
        }
    }
    .modelContainer(container)
}

#Preview("Accessibility Text") {
    let container = ModelContainerFactory.makePreview()
    ScrollView {
        if let leaf = Tree.previewSample(in: container).allLeaves.first {
            LeafLabelPanel(leaf: leaf, collectorID: nil)
                .padding()
                .dynamicTypeSize(.accessibility2)
        }
    }
    .modelContainer(container)
}
