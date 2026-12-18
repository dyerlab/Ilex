//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ByteTIFF.swift
//  Ilex
//
//  ImageIO turns a palette TIFF into colours, which loses the class codes, so the
//  raw cells are read here. Only what the land-cover service sends is supported:
//  one 8-bit sample per pixel, uncompressed, in strips or tiles, either byte order.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// An 8-bit single-band raster read from a baseline TIFF.
nonisolated struct ByteTIFF: Sendable {
    let width: Int
    let height: Int
    /// Row-major cell values.
    let cells: [UInt8]

    /// The value at a column and row.
    subscript(column: Int, row: Int) -> UInt8 {
        cells[row * width + column]
    }

    /// Why a TIFF couldn't be read.
    enum ReadError: Error {
        case notTIFF
        case unsupported(String)
        case truncated
    }

    /// Reads the first image of a TIFF.
    ///
    /// - Parameter data: The file.
    /// - Throws: `ReadError` for anything but uncompressed 8-bit single-band data.
    init(data: Data) throws {
        let bytes = [UInt8](data)
        guard bytes.count >= 8 else { throw ReadError.notTIFF }
        let bigEndian: Bool
        switch (bytes[0], bytes[1]) {
        case (0x4D, 0x4D): bigEndian = true
        case (0x49, 0x49): bigEndian = false
        default: throw ReadError.notTIFF
        }
        func u16(_ offset: Int) throws -> Int {
            guard offset + 2 <= bytes.count else { throw ReadError.truncated }
            let b0 = Int(bytes[offset]), b1 = Int(bytes[offset + 1])
            return bigEndian ? b0 << 8 | b1 : b1 << 8 | b0
        }
        func u32(_ offset: Int) throws -> Int {
            guard offset + 4 <= bytes.count else { throw ReadError.truncated }
            let b = (0..<4).map { Int(bytes[offset + $0]) }
            return bigEndian ? b[0] << 24 | b[1] << 16 | b[2] << 8 | b[3] : b[3] << 24 | b[2] << 16 | b[1] << 8 | b[0]
        }
        guard try u16(2) == 42 else { throw ReadError.notTIFF }
        let directory = try u32(4)
        let entryCount = try u16(directory)
        // Each tag's values: SHORT (3) and LONG (4) are inline when they fit in 4 bytes.
        var tags: [Int: [Int]] = [:]
        for index in 0..<entryCount {
            let entry = directory + 2 + index * 12
            let tag = try u16(entry), type = try u16(entry + 2), count = try u32(entry + 4)
            let size: Int
            switch type {
            case 3: size = 2
            case 4: size = 4
            default: continue
            }
            let start = count * size <= 4 ? entry + 8 : try u32(entry + 8)
            tags[tag] = try (0..<count).map { size == 2 ? try u16(start + $0 * 2) : try u32(start + $0 * 4) }
        }
        func value(_ tag: Int, default fallback: Int? = nil) throws -> Int {
            if let value = tags[tag]?.first { return value }
            if let fallback { return fallback }
            throw ReadError.unsupported("missing tag \(tag)")
        }
        let width = try value(256), height = try value(257)
        guard try value(258, default: 1) == 8 else { throw ReadError.unsupported("bits per sample") }
        guard try value(277, default: 1) == 1 else { throw ReadError.unsupported("samples per pixel") }
        guard try value(259, default: 1) == 1 else { throw ReadError.unsupported("compression") }

        var cells = [UInt8](repeating: 0, count: width * height)
        if let offsets = tags[324] {
            // Tiled: tiles run left to right, top to bottom, each a full tileWidth × tileHeight block.
            let tileWidth = try value(322), tileHeight = try value(323)
            let across = (width + tileWidth - 1) / tileWidth
            for (index, offset) in offsets.enumerated() {
                let top = index / across * tileHeight, left = index % across * tileWidth
                for row in 0..<tileHeight where top + row < height {
                    for column in 0..<tileWidth where left + column < width {
                        let source = offset + row * tileWidth + column
                        guard source < bytes.count else { throw ReadError.truncated }
                        cells[(top + row) * width + left + column] = bytes[source]
                    }
                }
            }
        } else if let offsets = tags[273] {
            // Strips: consecutive rows.
            let rowsPerStrip = try value(278, default: height)
            for (index, offset) in offsets.enumerated() {
                let firstRow = index * rowsPerStrip
                let rows = min(rowsPerStrip, height - firstRow)
                guard rows > 0 else { break }
                let length = rows * width
                guard offset + length <= bytes.count else { throw ReadError.truncated }
                cells.replaceSubrange(firstRow * width..<firstRow * width + length,
                                      with: bytes[offset..<offset + length])
            }
        } else {
            throw ReadError.unsupported("no strips or tiles")
        }
        self.width = width
        self.height = height
        self.cells = cells
    }
}
