//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ProtocolUpgrade.swift
//  Ilex
//
//  Holly v2 is v1 with the look-alike and scraping labels taken out; the keys
//  that remain mean the same thing. A v1 tree that uses none of the removed
//  labels is therefore a valid v2 tree, and moving it to v2 gives it the
//  one-row label panel. Trees that do use them stay on v1 so nothing is lost.
//  Runs at each launch; it only ever changes trees that still qualify.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

/// Moves trees to a newer protocol version when their labels allow it.
enum ProtocolUpgrade {
    /// Moves holly v1 trees whose labels all exist in v2 to v2, and saves.
    ///
    /// - Parameter context: The store.
    /// - Returns: How many trees moved.
    @discardableResult
    static func moveHollyV1TreesToV2(in context: ModelContext) -> Int {
        guard let v2 = ProtocolLibrary.find(id: "holly", version: 2) else { return 0 }
        let allowed = Set(v2.labels.map(\.key))
        let trees = (try? context.fetch(FetchDescriptor<Tree>())) ?? []
        var moved = 0
        for tree in trees where tree.protocolID == "holly" && tree.protocolVersion == 1 {
            let keys = tree.allLeaves.flatMap { $0.sortedLabels.map(\.key) }
            guard keys.allSatisfy(allowed.contains) else { continue }
            tree.protocolVersion = 2
            moved += 1
        }
        if moved > 0 {
            try? context.save()
        }
        return moved
    }
}
