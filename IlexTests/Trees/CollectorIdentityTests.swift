//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CollectorIdentityTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import Ilex

/// Tests that the collector ID is created once and then kept.
struct CollectorIdentityTests {
    private let defaults: UserDefaults

    init() throws {
        let suite = "CollectorIdentityTests-\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suite))
    }

    @Test func idIsCreatedOnceAndKept() throws {
        let first = CollectorIdentity.current(in: defaults)
        let second = CollectorIdentity.current(in: defaults)
        #expect(UUID(uuidString: first) != nil)
        #expect(first == second)
    }

    @Test func anInvalidStoredIDIsReplaced() {
        defaults.set("not a uuid", forKey: SettingsKey.collectorID)
        #expect(UUID(uuidString: CollectorIdentity.current(in: defaults)) != nil)
    }
}
