//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeNumbering.swift
//  Ilex
//
//  Tree numbers come from a stored per-device counter, not the highest number + 1,
//  so deleting the last tree never hands its number to the next one. The counter
//  lives in UserDefaults, which doesn't sync: two of one person's devices used
//  offline can both issue the same number, which is fine because exports merge on
//  the UUID.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Rules for issuing tree numbers.
nonisolated enum TreeNumbering {
    /// The number a new tree gets.
    ///
    /// - Parameters:
    ///   - stored: The stored counter; `0` or less means never set.
    ///   - existing: Numbers of the trees already recorded.
    /// - Returns: `stored` when it is set, otherwise one more than the highest existing number.
    static func next(stored: Int, existing: [Int]) -> Int {
        stored > 0 ? stored : (existing.max() ?? 0) + 1
    }

    /// Whether issuing from `next` can repeat a number already used.
    ///
    /// - Parameters:
    ///   - next: The next number that will be issued.
    ///   - existing: Numbers of the trees already recorded.
    /// - Returns: `true` when `next` is not above every existing number.
    static func mayDuplicate(next: Int, existing: [Int]) -> Bool {
        guard let highest = existing.max() else { return false }
        return next <= highest
    }
}
