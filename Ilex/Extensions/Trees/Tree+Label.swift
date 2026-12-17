//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Tree+Label.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

extension Tree {
    /// Label for field tags and exports: "RD-12", or "12" when no collector is set.
    var label: String {
        let initials = collector?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return initials.isEmpty ? "\(treeNumber)" : "\(initials)-\(treeNumber)"
    }
}
