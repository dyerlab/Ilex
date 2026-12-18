//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeMapMarker.swift
//  Ilex
//
//  The herbivory marker is a bare Swift Charts pie: PresentationZen's PiePlot
//  writes text in every slice, which is unreadable at marker size. Trees with no
//  labelled leaves show a plain gray disc so they still read as "not done yet".
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PresentationZenCore
import SwiftData
import SwiftUI

/// A small pie of a tree's leaves by herbivory category, for the map.
struct HerbivoryMarker: View {
    @ScaledMetric(relativeTo: .caption) private var size = Constants.mapPieSize
    let summary: HerbivorySummary

    var body: some View {
        ZStack {
            Circle()
                .fill(.white)
                .shadow(radius: 2)
            if summary.slices.isEmpty {
                Circle()
                    .fill(.gray)
                    .padding(Constants.mapPieRing)
            } else {
                PiePlot(summary.dataTable,
                        innerRadius: 0,
                        colors: summary.colorsByTitle,
                        style: .sparkline,
                        sliceOrder: .table,
                        angularInset: 0)
                .padding(Constants.mapPieRing)
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityValue(Text(HerbivorySummarySection.spokenSummary(summary)))
    }
}

/// The map's marker switch and the legend for the current marker style.
struct MapLegend: View {
    @Binding var markers: MapMarkerStyle
    let categories: [HerbivoryCategory]

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.rowLineSpacing) {
            Picker("Show on Map", selection: $markers) {
                ForEach(MapMarkerStyle.allCases) { style in
                    Text(style.title).tag(style)
                }
            }
            .pickerStyle(.segmented)
            .fixedSize()
            .padding(.bottom, Constants.rowLineSpacing)
            switch markers {
            case .sex:
                ForEach(MapMarkerStyle.sexKeys, id: \.symbol) { key in
                    entry(color: key.color, text: "\(key.symbol)  \(String(localized: key.title))")
                }
            case .herbivory:
                ForEach(categories) { category in
                    entry(color: category.color, text: category.title)
                }
                entry(color: .gray, text: String(localized: "Not labelled"))
            }
        }
        .font(.caption)
        .padding(Constants.mapLegendPadding)
        .glassEffect(.regular, in: .rect(cornerRadius: Constants.mapLegendCornerRadius))
    }

    private func entry(color: Color, text: String) -> some View {
        HStack(spacing: Constants.categoryIconSpacing) {
            Circle()
                .fill(color)
                .frame(width: Constants.mapLegendSwatch, height: Constants.mapLegendSwatch)
            Text(text)
        }
    }
}
