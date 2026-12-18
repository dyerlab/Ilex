//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  MapMarkerStyle.swift
//  Ilex
//
//  Sex is shown by colour and by a ♀ / ♂ / ? glyph, so it never depends on colour
//  alone. Female is holly-berry red, male a blue far from it for colour-blind
//  readers, unknown gray.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// What the home map's tree markers show.
enum MapMarkerStyle: String, CaseIterable, Identifiable {
    /// Coloured by tree sex.
    case sex
    /// A pie of the tree's leaves by herbivory category.
    case herbivory

    /// Stable identity for SwiftUI.
    var id: String { rawValue }

    /// Display name.
    var title: LocalizedStringResource {
        switch self {
        case .sex: "Sex"
        case .herbivory: "Herbivory"
        }
    }

    /// SF Symbol for the picker.
    var systemImage: String {
        switch self {
        case .sex: "circle.lefthalf.filled"
        case .herbivory: "chart.pie"
        }
    }

    /// How one sex value is drawn.
    struct SexKey {
        let title: LocalizedStringResource
        let symbol: String
        let color: Color
    }

    /// Female, male and unknown, in legend order.
    static let sexKeys = [
        SexKey(title: "Female", symbol: "♀", color: Color(red: 190 / 255, green: 22 / 255, blue: 34 / 255)),
        SexKey(title: "Male", symbol: "♂", color: Color(red: 36 / 255, green: 90 / 255, blue: 190 / 255)),
        SexKey(title: "Unknown", symbol: "?", color: Color(red: 110 / 255, green: 110 / 255, blue: 115 / 255)),
    ]

    /// How a tree of a sex is drawn.
    ///
    /// - Parameter sex: The tree's sex, `nil` when unknown.
    /// - Returns: Its colour and glyph.
    static func key(for sex: TreeSex?) -> SexKey {
        switch sex {
        case .female: sexKeys[0]
        case .male: sexKeys[1]
        case nil: sexKeys[2]
        }
    }
}
