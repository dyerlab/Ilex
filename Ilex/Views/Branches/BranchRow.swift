//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  BranchRow.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// One sampling unit in a tree's branch list, with how many leaves it has.
struct BranchRow: View {
    let unit: SamplingUnitSpec
    let branch: Branch?

    var body: some View {
        LabeledContent {
            if let branch, !(branch.leaves ?? []).isEmpty {
                Text("\(branch.labelledLeafCount) leaves")
            } else {
                Text("Not sampled")
            }
        } label: {
            Label {
                Text(unit.title)
            } icon: {
                Text(unit.key)
                    .font(.caption.weight(.bold))
                    .accessibilityHidden(true)
            }
        }
    }
}

// MARK: - Previews

#Preview {
    let container = ModelContainerFactory.makePreview()
    let tree = Tree.previewSample(in: container)
    List {
        ForEach(tree.displayedUnits) { unit in
            BranchRow(unit: unit, branch: tree.branch(for: unit.key))
        }
    }
    .modelContainer(container)
}
