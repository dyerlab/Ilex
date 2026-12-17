//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LeafDamage.swift
//  Ilex
//
//  Clean is deliberately not a case: it is exclusive of every damage type, so it
//  lives as its own flag on LeafScore rather than as one more toggle.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Kinds of herbivory scored on a leaf; a leaf can show any combination.
nonisolated enum LeafDamage: String, CaseIterable, Identifiable, Sendable {
    /// Leaf-miner tunnels or blotches.
    case miner
    /// Caterpillar feeding.
    case caterpillar
    /// Holes through the leaf.
    case holes
    /// Any other herbivory.
    case other

    /// Stable identity for SwiftUI lists.
    var id: String { rawValue }

    /// Display name.
    var title: LocalizedStringResource {
        switch self {
        case .miner: "Miner"
        case .caterpillar: "Caterpillar"
        case .holes: "Holes"
        case .other: "Other"
        }
    }

    /// SF Symbol shown on the scoring button.
    var systemImage: String {
        switch self {
        case .miner: "scribble"
        case .caterpillar: "ant"
        case .holes: "circle.dashed"
        case .other: "questionmark.circle"
        }
    }
}
