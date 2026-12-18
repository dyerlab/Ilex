//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CSVTable.swift
//  Ilex
//
//  Reads the CSV files Ilex writes (RFC 4180: quoted fields with doubled quotes,
//  commas and line breaks inside quotes, CRLF or LF, leading byte-order mark),
//  so files edited in Excel or R and saved back still read.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// A CSV file as named columns.
nonisolated struct CSVTable: Sendable {
    /// Column names from the first record.
    let header: [String]
    /// Records after the header, each keyed by column name.
    let rows: [[String: String]]

    /// Parses a file.
    ///
    /// - Parameter text: The file's contents.
    init(_ text: String) {
        let records = Self.records(in: text)
        header = records.first ?? []
        let header = header
        rows = records.dropFirst()
            .filter { !($0.count == 1 && $0[0].isEmpty) }
            .map { fields in
                Dictionary(zip(header, fields + Array(repeating: "", count: max(0, header.count - fields.count))),
                           uniquingKeysWith: { first, _ in first })
            }
    }

    /// Splits text into records of fields.
    static func records(in text: String) -> [[String]] {
        var records: [[String]] = []
        var fields: [String] = []
        var field = ""
        var inQuotes = false
        var characters = text.unicodeScalars.makeIterator()
        if text.unicodeScalars.first == "\u{FEFF}" { _ = characters.next() }
        var pending: Unicode.Scalar? = nil
        func next() -> Unicode.Scalar? {
            if let scalar = pending { pending = nil; return scalar }
            return characters.next()
        }
        while let scalar = next() {
            if inQuotes {
                if scalar == "\"" {
                    if let following = next() {
                        if following == "\"" {
                            field.unicodeScalars.append("\"")
                        } else {
                            inQuotes = false
                            pending = following
                        }
                    } else {
                        inQuotes = false
                    }
                } else {
                    field.unicodeScalars.append(scalar)
                }
                continue
            }
            switch scalar {
            case "\"":
                inQuotes = true
            case ",":
                fields.append(field)
                field = ""
            case "\r", "\n":
                if scalar == "\r", let following = next(), following != "\n" { pending = following }
                fields.append(field)
                records.append(fields)
                fields = []
                field = ""
            default:
                field.unicodeScalars.append(scalar)
            }
        }
        if !field.isEmpty || !fields.isEmpty {
            fields.append(field)
            records.append(fields)
        }
        return records
    }
}
