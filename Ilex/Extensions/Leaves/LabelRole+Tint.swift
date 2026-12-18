//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LabelRole+Tint.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

extension LabelRole {
    /// Fill of a selected button in a group with this role.
    var tint: Color {
        switch self {
        case .clear: Constants.cleanTint
        case .damage: Constants.damageTint
        case .lookalike: Constants.lookalikeTint
        case .unsure: Constants.unsureTint
        }
    }
}
