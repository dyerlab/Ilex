//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeDatum.swift
//  Ilex
//
//  One row per tree for the Explore charts. Herbivory here is per tree (share of
//  that tree's labelled leaves with damage), so each tree counts once, unlike the
//  pooled shares on the tree list. The straight-line fit is ordinary least
//  squares, a quick look for students, not a test; the analysis belongs in R.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A tree's values for plotting.
nonisolated struct TreeDatum: Identifiable, Sendable {
    let id: UUID
    let label: String
    let sex: TreeSex?
    /// Labelled leaves on the tree.
    let labelledLeaves: Int
    /// Share of labelled leaves with herbivory, 0–1; `nil` without labelled leaves.
    let herbivory: Double?
    /// Land cover around the tree, if fetched.
    let landCover: LandCoverComposition?

    /// The tree's share of a gradient, 0–1, if its land cover is known.
    func share(of gradient: HabitatGradient) -> Double? {
        landCover?.fraction(of: gradient)
    }
}

extension TreeDatum {
    /// Builds a datum from a tree.
    ///
    /// - Parameters:
    ///   - tree: The tree.
    ///   - landCover: Its land cover, if known.
    @MainActor
    init(tree: Tree, landCover: LandCoverComposition?) {
        let summary = HerbivorySummary(leaves: tree.allLeaves)
        self.init(id: tree.id, label: tree.label, sex: tree.sex, labelledLeaves: summary.labelledLeaves,
                  herbivory: summary.damagedFraction, landCover: landCover)
    }
}
