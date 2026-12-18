//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  HerbivoryCategory+Color.swift
//  Ilex
//
//  Each category keeps one colour everywhere (charts, map pies, legends), matching
//  the label buttons: green for no herbivory, slate for look-alikes, gray for can't
//  tell. Damage types take warm colours in protocol order, so a given type looks
//  the same on every tree and branch.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

extension HerbivoryCategory {
    /// Colours for single damage types, in protocol order.
    static let damagePalette: [Color] = [
        Color(red: 179 / 255, green: 71 / 255, blue: 0),      // orange (leaf mine)
        Color(red: 196 / 255, green: 148 / 255, blue: 0),     // amber (opened mine)
        Color(red: 176 / 255, green: 32 / 255, blue: 92 / 255),  // raspberry (chewing)
        Color(red: 122 / 255, green: 70 / 255, blue: 36 / 255),  // brown (scraping)
        Color(red: 106 / 255, green: 61 / 255, blue: 154 / 255), // plum
    ]
    /// Colour of leaves with two or more damage types.
    static let multipleColor = Color(red: 128 / 255, green: 16 / 255, blue: 16 / 255)

    /// The category's colour.
    var color: Color {
        switch role {
        case .clear: Constants.cleanTint
        case .lookalike: Constants.lookalikeTint
        case .unsure: Constants.unsureTint
        case .damage:
            if let damageIndex {
                Self.damagePalette[damageIndex % Self.damagePalette.count]
            } else {
                Self.multipleColor
            }
        }
    }
}

extension HerbivorySummary {
    /// Colour for each slice, keyed by its title, as `PiePlot` expects.
    var colorsByTitle: [String: Color] {
        Dictionary(slices.map { ($0.category.title, $0.category.color) }, uniquingKeysWith: { first, _ in first })
    }
}
