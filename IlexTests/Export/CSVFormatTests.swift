//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CSVFormatTests.swift
//  IlexTests
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import Testing
@testable import Ilex

/// Tests for CSV escaping and locale-independent value formatting.
struct CSVFormatTests {
    @Test func plainFieldsAreLeftAlone() {
        #expect(CSVFormat.escape("RD-12") == "RD-12")
    }

    @Test func fieldsWithCommasQuotesOrLineBreaksAreQuoted() {
        #expect(CSVFormat.escape("north side, shaded") == "\"north side, shaded\"")
        #expect(CSVFormat.escape("a \"big\" tree") == "\"a \"\"big\"\" tree\"")
        #expect(CSVFormat.escape("line one\nline two") == "\"line one\nline two\"")
    }

    @Test func fileStartsWithByteOrderMarkAndUsesCRLF() {
        let file = CSVFormat.file(header: ["a", "b"], rows: [["1", "2"]])
        #expect(file == "\u{FEFF}a,b\r\n1,2\r\n")
    }

    @Test func numbersAlwaysUseAPointAndEmptyForMissing() {
        #expect(CSVFormat.number(37.54851234, decimals: 7) == "37.5485123")
        #expect(CSVFormat.number(18.5, decimals: 1) == "18.5")
        #expect(CSVFormat.number(nil, decimals: 1) == "")
    }

    @Test func flagsAreRLogicals() {
        #expect(CSVFormat.flag(true) == "TRUE")
        #expect(CSVFormat.flag(false) == "FALSE")
    }

    @Test func timestampsAreISO8601WithAnOffset() throws {
        let text = CSVFormat.timestamp(Date(timeIntervalSince1970: 0))
        #expect(try #/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(Z|[+-]\d{2}:\d{2})$/#.wholeMatch(in: text) != nil)
        #expect(CSVFormat.timestamp(nil) == "")
    }
}
