//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeHeroView.swift
//  Ilex
//
//  The top of the tree page: the tree's photo filling the width, with its number,
//  sex and position over a dark scrim at the bottom, and a herbivory donut in the
//  corner. The legend and totals sit just under the photo so the donut stays
//  small. Without a photo a green panel stands in, so the layout doesn't jump.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Charts
import SwiftData
import SwiftUI
import UIKit

/// A form section showing the tree's photo with its identity, position and herbivory over it.
struct TreeHeroSection: View {
    let tree: Tree
    /// True while GPS readings are being collected for this tree.
    let isLocating: Bool

    var body: some View {
        let summary = HerbivorySummary(leaves: tree.allLeaves)
        Section {
            TreeHeroView(tree: tree, summary: summary, isLocating: isLocating)
                .listRowInsets(EdgeInsets())
        } footer: {
            if summary.labelledLeaves > 0 {
                VStack(alignment: .leading, spacing: Constants.rowLineSpacing) {
                    HerbivoryLegend(summary: summary)
                    Text(HerbivorySummarySection.totalsLine(summary))
                }
                .padding(.top, Constants.rowLineSpacing)
            }
        }
    }
}

/// The photo with overlays.
struct TreeHeroView: View {
    @ScaledMetric private var height = Constants.heroHeight
    let tree: Tree
    let summary: HerbivorySummary
    let isLocating: Bool

    var body: some View {
        Color.clear
            .frame(height: height)
            .frame(maxWidth: .infinity)
            .background {
                if let photo = tree.photo {
                    HeroPhoto(photo: photo)
                } else {
                    placeholder
                }
            }
            .overlay {
                LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .center, endPoint: .bottom)
            }
            .overlay(alignment: .bottomLeading) {
                identity
                    .padding()
            }
            .overlay(alignment: .topTrailing) {
                if summary.labelledLeaves > 0 {
                    HerbivoryDonut(summary: summary)
                        .padding()
                }
            }
            .clipped()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(accessibilityText))
    }

    // MARK: - Parts

    private var placeholder: some View {
        ZStack {
            LinearGradient(colors: [Constants.cleanTint.opacity(0.9), Constants.cleanTint.opacity(0.5)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Image(systemName: "tree.fill")
                .font(.system(size: Constants.heroPlaceholderSymbolSize))
                .foregroundStyle(.white.opacity(0.35))
        }
    }

    private var identity: some View {
        VStack(alignment: .leading, spacing: Constants.rowLineSpacing) {
            HStack(alignment: .firstTextBaseline, spacing: Constants.categoryIconSpacing) {
                Text("Tree \(tree.label)")
                    .font(.largeTitle.bold())
                let key = MapMarkerStyle.key(for: tree.sex)
                Text(key.symbol)
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, Constants.categoryBadgePadding)
                    .background(key.color, in: .capsule)
            }
            Label(locationText, systemImage: tree.hasLocation ? "location.fill" : "location.slash")
                .font(.subheadline.monospacedDigit())
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.4), radius: 3)
    }

    private var locationText: String {
        if tree.hasLocation {
            return tree.coordinateText
        }
        return isLocating ? String(localized: "Locating…") : String(localized: "No position yet")
    }

    private var accessibilityText: String {
        var parts = [String(localized: "Tree \(tree.label)"),
                     String(localized: MapMarkerStyle.key(for: tree.sex).title),
                     locationText]
        if let fraction = summary.damagedFraction {
            parts.append(String(localized: "\(fraction.formatted(.percent.precision(.fractionLength(0)))) of labelled leaves with herbivory"))
        }
        return parts.joined(separator: ", ")
    }
}

/// The tree photo filling the hero, decoded off the main thread.
private struct HeroPhoto: View {
    let photo: TreePhoto
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            Color(.secondarySystemBackground)
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            }
        }
        .task(id: photo.id) {
            guard let data = photo.imageData, let decoded = UIImage(data: data) else { return }
            image = await decoded.byPreparingForDisplay()
        }
    }
}

/// A donut of the leaves by herbivory category, optionally with the share damaged in the middle.
struct HerbivoryDonut: View {
    @ScaledMetric private var size: CGFloat
    let summary: HerbivorySummary
    let showsValue: Bool

    /// Creates a donut.
    ///
    /// - Parameters:
    ///   - summary: The leaves to draw.
    ///   - size: Diameter before Dynamic Type scaling.
    ///   - showsValue: Writes the share with herbivory in the hole.
    init(summary: HerbivorySummary, size: CGFloat = Constants.heroDonutSize, showsValue: Bool = true) {
        self.summary = summary
        self.showsValue = showsValue
        _size = ScaledMetric(wrappedValue: size)
    }

    var body: some View {
        Chart(summary.slices) { slice in
            SectorMark(angle: .value("Leaves", slice.leaves),
                       innerRadius: .ratio(0.6),
                       angularInset: 1)
                .foregroundStyle(slice.category.color)
        }
        .chartLegend(.hidden)
        .chartBackground { _ in
            if showsValue {
                Text(summary.damagedFraction ?? 0, format: .percent.precision(.fractionLength(0)))
                    .font(.title3.bold().monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, size * 0.2)
            }
        }
        .padding(Constants.heroDonutPadding)
        .frame(width: size, height: size)
        .glassEffect(.regular, in: .circle)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Herbivory"))
        .accessibilityValue(Text(HerbivorySummarySection.spokenSummary(summary)))
    }
}

// MARK: - Previews

#Preview("With Photo") {
    let container = ModelContainerFactory.makePreview()
    Form {
        TreeHeroSection(tree: Tree.previewSample(in: container), isLocating: false)
    }
    .modelContainer(container)
}

#Preview("No Photo") {
    Form {
        TreeHeroSection(tree: Tree(treeNumber: 4), isLocating: true)
    }
    .modelContainer(ModelContainerFactory.makeInMemory())
}
