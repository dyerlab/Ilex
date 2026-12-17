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
//  Selected buttons use the prominent glass style rather than only a colour
//  change, so the state stays readable in bright sun and with Reduce Transparency.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// A large toggle button for one leaf category.
struct LeafCategoryButton: View {
    let title: LocalizedStringResource
    let systemImage: String
    let isOn: Bool
    let tint: Color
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
                Text(title)
                    .font(.caption)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, minHeight: Constants.categoryButtonHeight)
        }
        .tint(tint)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

// MARK: - Previews

#Preview {
    HStack {
        LeafCategoryButton(title: "Clean", systemImage: "leaf", isOn: true, tint: .green) {}
        LeafCategoryButton(title: "Caterpillar", systemImage: "ant", isOn: false, tint: .orange) {}
    }
    .padding()
}
