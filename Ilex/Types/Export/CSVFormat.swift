//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CSVFormat.swift
//  Ilex
//
//  Everything is written locale-independently: String(format:) always uses '.' for
//  decimals, whatever the phone's region, so a German-region phone can't produce
//  '52,1234' and break the columns. Output is RFC 4180 (CRLF, quoted fields)
//  with a UTF-8 byte-order mark so Excel shows accented notes correctly; readr
//  ignores the mark.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Formatting rules for the exported CSV files.
nonisolated enum CSVFormat {
    /// UTF-8 byte-order mark written at the start of each file.
    static let byteOrderMark = "\u{FEFF}"
    /// Line ending between records.
    static let lineEnding = "\r\n"

    /// Joins fields into one CSV record, escaping each as needed.
    ///
    /// - Parameter fields: Field values in column order.
    /// - Returns: The record without a line ending.
    static func record(_ fields: [String]) -> String {
        fields.map(escape).joined(separator: ",")
    }

    /// Builds a complete file: byte-order mark, header, then one record per row.
    ///
    /// - Parameters:
    ///   - header: Column names.
    ///   - rows: Field values for each record.
    /// - Returns: The file contents.
    static func file(header: [String], rows: [[String]]) -> String {
        byteOrderMark + ([header] + rows).map(record).map { $0 + lineEnding }.joined()
    }

    /// Quotes a field when it contains a comma, quote or line break, doubling any quotes inside it.
    ///
    /// - Parameter field: Raw field value.
    /// - Returns: The field as written to the file.
    static func escape(_ field: String) -> String {
        guard field.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" || $0 == "\r" }) else { return field }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    /// A number with a fixed count of decimals and a '.' separator; empty for `nil`.
    ///
    /// - Parameters:
    ///   - value: Number to write.
    ///   - decimals: Digits after the decimal point.
    /// - Returns: The formatted number.
    static func number(_ value: Double?, decimals: Int) -> String {
        guard let value else { return "" }
        return String(format: "%.\(decimals)f", value)
    }

    /// `TRUE` or `FALSE`, which readr reads as logicals.
    ///
    /// - Parameter value: Flag to write.
    /// - Returns: The flag as text.
    static func flag(_ value: Bool) -> String {
        value ? "TRUE" : "FALSE"
    }

    /// An ISO 8601 timestamp with the phone's time-zone offset, e.g. `2026-12-17T14:05:09-05:00`.
    ///
    /// - Parameter date: Time to write.
    /// - Returns: The timestamp.
    static func timestamp(_ date: Date?) -> String {
        guard let date else { return "" }
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = .current
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }
}
