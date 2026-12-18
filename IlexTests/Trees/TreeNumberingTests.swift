//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeNumberingTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Testing
@testable import Ilex

/// Tests for issuing tree numbers from the stored counter.
struct TreeNumberingTests {
    @Test func unsetCounterContinuesFromTheHighestTree() {
        #expect(TreeNumbering.next(stored: 0, existing: [1, 2, 7]) == 8)
        #expect(TreeNumbering.next(stored: 0, existing: []) == 1)
    }

    @Test func setCounterWinsEvenAfterTheLastTreeIsDeleted() {
        #expect(TreeNumbering.next(stored: 9, existing: [1, 2]) == 9)
    }

    @Test func duplicatesAreFlaggedOnlyWhenTheCounterIsAtOrBelowAnExistingNumber() {
        #expect(TreeNumbering.mayDuplicate(next: 3, existing: [1, 2, 7]))
        #expect(TreeNumbering.mayDuplicate(next: 7, existing: [7]))
        #expect(!TreeNumbering.mayDuplicate(next: 8, existing: [1, 7]))
        #expect(!TreeNumbering.mayDuplicate(next: 1, existing: []))
    }
}
