//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LeafRow.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// One scored leaf in a tree's leaf list.
struct LeafRow: View {
    let leaf: LeafScore

    var body: some View {
        LabeledContent {
            Text(leaf.summary)
        } label: {
            Text("Leaf \(leaf.position)")
            if let notes = leaf.notes {
                Text(notes)
            }
        }
    }
}

// MARK: - Previews

#Preview {
    let container = ModelContainerFactory.makePreview()
    List {
        ForEach(Tree.previewSample(in: container).sortedLeaves) { leaf in
            LeafRow(leaf: leaf)
        }
    }
    .modelContainer(container)
}
