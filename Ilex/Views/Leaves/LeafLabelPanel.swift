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

    var body: some View {
        let samplingProtocol = leaf.samplingProtocol
        VStack(alignment: .leading, spacing: Constants.labelGroupSpacing) {
            ForEach(samplingProtocol.labelGroups) { group in
                groupView(group, labels: samplingProtocol.labels(in: group.key))
            }
        }
        .sensoryFeedback(.selection, trigger: leaf.labelCode)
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
