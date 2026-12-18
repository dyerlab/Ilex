//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LeafCategoryButton.swift
//  Ilex
//
//  Selected buttons use prominent glass filled with a dark tint and white text;
//  unselected ones use plain glass with primary-coloured text. Both keep strong
//  contrast in sun and in dark mode, and a checkmark marks selection so it never
//  depends on colour alone.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// A large toggle button for one leaf label.
struct LeafCategoryButton: View {
    @ScaledMetric(relativeTo: .caption) private var minimumHeight = Constants.categoryButtonHeight
    @ScaledMetric(relativeTo: .title2) private var iconHeight = Constants.iconButtonHeight
    let title: String
    let systemImage: String
    let isOn: Bool
    let tint: Color
    /// Text in place of the checkmark when on, such as a count.
    var badge: String?
    /// False shows the icon alone, with the title read by VoiceOver.
    var showsTitle = true
    let action: () -> Void

    var body: some View {
        if isOn {
            button.buttonStyle(.glassProminent)
        } else {
            button.buttonStyle(.glass)
        }
    }

    private var button: some View {
        Button(action: action) {
            VStack(spacing: Constants.categoryIconSpacing) {
                Image(systemName: systemImage)
                    .font(.title2)
                if showsTitle {
                    Text(title)
                        .font(.caption.weight(isOn ? .semibold : .regular))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .foregroundStyle(isOn ? Color.white : Color.primary)
            .frame(maxWidth: .infinity, minHeight: showsTitle ? minimumHeight : iconHeight)
            .overlay(alignment: .topTrailing) {
                if isOn, let badge {
                    Text(badge)
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(tint)
                        .padding(.horizontal, Constants.categoryBadgePadding)
                        .background(.white, in: .capsule)
                        .padding(-Constants.categoryCheckmarkInset)
                        .accessibilityHidden(true)
                } else if isOn {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(-Constants.categoryCheckmarkInset)
                        .accessibilityHidden(true)
                }
            }
        }
        .tint(tint)
        .buttonBorderShape(showsTitle ? .automatic : .roundedRectangle(radius: Constants.iconButtonCornerRadius))
        .accessibilityLabel(Text(title))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

// MARK: - Previews

#Preview("States") {
    HStack {
        LeafCategoryButton(title: "Clean", systemImage: "leaf", isOn: true, tint: Constants.cleanTint) {}
        LeafCategoryButton(title: "Leaf mine", systemImage: "scribble.variable", isOn: true,
                           tint: Constants.damageTint, badge: "3") {}
        LeafCategoryButton(title: "Chewing", systemImage: "circle.dashed", isOn: false, tint: Constants.damageTint) {}
    }
    .padding()
}

#Preview("Dark") {
    HStack {
        LeafCategoryButton(title: "Clean", systemImage: "leaf", isOn: false, tint: Constants.cleanTint) {}
        LeafCategoryButton(title: "Fungal spot", systemImage: "circle.hexagongrid", isOn: true,
                           tint: Constants.lookalikeTint) {}
    }
    .padding()
    .preferredColorScheme(.dark)
}
