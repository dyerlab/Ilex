//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeRow.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// One tree in the tree list.
struct TreeRow: View {
    let tree: Tree

    var body: some View {
        VStack(alignment: .leading, spacing: Constants.rowLineSpacing) {
            Text("Tree \(tree.label)")
                .font(.headline)
            Text("""
                \(sexText) · \(tree.leavesCollected) leaves · \(tree.seedsCollected) seeds · \
                \(tree.labelledLeafCount) labelled
                """)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var sexText: String {
        tree.sex.map { String(localized: $0.title) } ?? String(localized: "Sex unknown")
    }
}

// MARK: - Previews

#Preview {
    let container = ModelContainerFactory.makePreview()
    List {
        TreeRow(tree: Tree.previewSample(in: container))
    }
    .modelContainer(container)
}
