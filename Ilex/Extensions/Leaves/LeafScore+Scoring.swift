//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LeafScore+Scoring.swift
//  Ilex
//
//  All score changes go through these methods so the clean/damage exclusivity
//  rule and the parent tree's updatedAt can't be bypassed by a view.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

extension LeafScore {
    /// Damage types recorded on this leaf, in display order.
    var damages: [LeafDamage] {
        LeafDamage.allCases.filter(has)
    }

    /// True once the leaf is marked clean or has at least one damage type.
    var isScored: Bool {
        isClean || !damages.isEmpty
    }

    /// Short description such as "Clean", "Miner, Holes" or "Not scored".
    var summary: String {
        if isClean { return String(localized: "Clean") }
        if damages.isEmpty { return String(localized: "Not scored") }
        return damages.map { String(localized: $0.title) }.formatted(.list(type: .and, width: .narrow))
    }

    /// Whether the leaf shows a damage type.
    ///
    /// - Parameter damage: Damage type to check.
    /// - Returns: `true` when that damage was recorded.
    func has(_ damage: LeafDamage) -> Bool {
        self[keyPath: Self.flag(for: damage)]
    }

    /// Toggles a damage type; turning one on clears ``isClean``.
    ///
    /// - Parameter damage: Damage type to toggle.
    func toggle(_ damage: LeafDamage) {
        let flag = Self.flag(for: damage)
        self[keyPath: flag].toggle()
        if self[keyPath: flag] {
            isClean = false
        }
        tree?.touch()
    }

    /// Toggles clean; turning it on clears every damage type.
    func toggleClean() {
        isClean.toggle()
        if isClean {
            for damage in LeafDamage.allCases {
                self[keyPath: Self.flag(for: damage)] = false
            }
        }
        tree?.touch()
    }

    /// Sets the notes, storing `nil` for empty text.
    ///
    /// - Parameter text: New notes.
    func setNotes(_ text: String) {
        let newValue = text.isEmpty ? nil : text
        guard notes != newValue else { return }
        notes = newValue
        tree?.touch()
    }

    private static func flag(for damage: LeafDamage) -> ReferenceWritableKeyPath<LeafScore, Bool> {
        switch damage {
        case .miner: \.hasMiner
        case .caterpillar: \.hasCaterpillar
        case .holes: \.hasHoles
        case .other: \.hasOther
        }
    }
}
