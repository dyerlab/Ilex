//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CollectorIdentity.swift
//  Ilex
//
//  A random ID per collector, created on first launch, so trees and labels can be
//  told apart even when two people share initials. It holds nothing personal. It
//  lives in UserDefaults for now; when a backend with sign-in is chosen, its
//  account ID takes over and this one is kept on existing records.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The collector ID stamped on new trees and labels.
nonisolated enum CollectorIdentity {
    /// The stored collector ID, created and stored first if there isn't one.
    ///
    /// - Parameter defaults: Where the ID is kept.
    /// - Returns: A UUID string.
    static func current(in defaults: UserDefaults = .standard) -> String {
        if let existing = defaults.string(forKey: SettingsKey.collectorID), UUID(uuidString: existing) != nil {
            return existing
        }
        let created = UUID().uuidString
        defaults.set(created, forKey: SettingsKey.collectorID)
        return created
    }
}
