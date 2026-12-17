//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LeafCategoryBar.swift
//  Ilex
//
//  Clean sits apart from the damage buttons, behind a divider, because it is
//  exclusive of them while they combine freely.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// The row of scoring buttons for one leaf: Clean, then the four damage types.
struct LeafCategoryBar: View {
    let leaf: LeafScore

    var body: some View {
        HStack(spacing: Constants.categoryButtonSpacing) {
            LeafCategoryButton(title: "Clean",
                               systemImage: "leaf",
                               isOn: leaf.isClean,
                               tint: .green) {
                leaf.toggleClean()
            }
            Divider()
                .frame(height: Constants.categoryDividerHeight)
            ForEach(LeafDamage.allCases) { damage in
                LeafCategoryButton(title: damage.title,
                                   systemImage: damage.systemImage,
                                   isOn: leaf.has(damage),
                                   tint: .orange) {
                    leaf.toggle(damage)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: leaf.summary)
    }
}

// MARK: - Previews

#Preview {
    let container = ModelContainerFactory.makePreview()
    VStack {
        ForEach(Tree.previewSample(in: container).sortedLeaves) { leaf in
            LeafCategoryBar(leaf: leaf)
        }
    }
    .padding()
    .modelContainer(container)
}
