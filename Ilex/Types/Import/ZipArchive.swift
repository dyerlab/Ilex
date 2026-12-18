//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ZipArchive.swift
//  Ilex
//
//  A reader for the zips Ilex (and Finder) write: the central directory at the
//  end, entries stored or deflated, sizes taken from the directory because
//  streamed zips leave them out of the local headers. ZIP64 and encryption are
//  refused. Inflate is Apple's Compression framework, whose ZLIB codec is raw
//  DEFLATE, the format zip uses. Each file's CRC-32 is checked.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Compression
import Foundation

/// The files in a zip archive.
nonisolated struct ZipArchive: Sendable {
    /// One file in the archive.
    struct Entry: Sendable {
        let path: String
        let method: Int
        let crc32: UInt32
        let compressedSize: Int
        let uncompressedSize: Int
        let localHeaderOffset: Int
    }

    /// Why an archive couldn't be read.
    enum ReadError: LocalizedError {
        case notZip
        case unsupported(String)
        case damaged(String)

        var errorDescription: String? {
            switch self {
            case .notZip: String(localized: "That file isn't a zip archive.")
            case .unsupported(let what): String(localized: "This zip uses \(what), which Ilex can't read.")
            case .damaged(let path): String(localized: "\(path) in the zip is damaged.")
            }
        }
    }

    private let bytes: Data
    /// Files by path, folders left out.
    let entries: [String: Entry]

    /// Reads an archive's directory.
    ///
    /// - Parameter data: The zip file.
    /// - Throws: `ReadError` if it isn't a readable zip.
    init(data: Data) throws {
        bytes = data
        let count = data.count
        // The end-of-central-directory record is in the last 22 + 65535 bytes.
        let searchStart = max(0, count - 22 - 65_535)
        var end: Int?
        var index = count - 22
        while index >= searchStart {
            if Self.u32(data, index) == 0x0605_4B50 { end = index; break }
            index -= 1
        }
        guard let end else { throw ReadError.notZip }
        let entryCount = Int(Self.u16(data, end + 10))
        let directoryOffset = Int(Self.u32(data, end + 16))
        guard directoryOffset != 0xFFFF_FFFF, entryCount != 0xFFFF else { throw ReadError.unsupported("ZIP64") }

        var entries: [String: Entry] = [:]
        var cursor = directoryOffset
        for _ in 0..<entryCount {
            guard cursor + 46 <= count, Self.u32(data, cursor) == 0x0201_4B50 else { throw ReadError.notZip }
            let flags = Self.u16(data, cursor + 8)
            let method = Int(Self.u16(data, cursor + 10))
            let crc = Self.u32(data, cursor + 16)
            let compressed = Int(Self.u32(data, cursor + 20))
            let uncompressed = Int(Self.u32(data, cursor + 24))
            let nameLength = Int(Self.u16(data, cursor + 28))
            let extraLength = Int(Self.u16(data, cursor + 30))
            let commentLength = Int(Self.u16(data, cursor + 32))
            let localOffset = Int(Self.u32(data, cursor + 42))
            guard cursor + 46 + nameLength <= count else { throw ReadError.notZip }
            let nameBytes = data.subdata(in: data.startIndex + cursor + 46..<data.startIndex + cursor + 46 + nameLength)
            let path = String(decoding: nameBytes, as: UTF8.self)
            cursor += 46 + nameLength + extraLength + commentLength
            if flags & 1 != 0 { throw ReadError.unsupported("encryption") }
            if compressed == 0xFFFF_FFFF || uncompressed == 0xFFFF_FFFF { throw ReadError.unsupported("ZIP64") }
            guard !path.hasSuffix("/"), !path.hasPrefix("__MACOSX/") else { continue }
            entries[path] = Entry(path: path, method: method, crc32: crc, compressedSize: compressed,
                                  uncompressedSize: uncompressed, localHeaderOffset: localOffset)
        }
        self.entries = entries
    }

    /// The paths of all files.
    var paths: [String] {
        entries.keys.sorted()
    }

    /// A file's contents, or `nil` if the archive has no such file.
    ///
    /// - Throws: `ReadError` if the file is damaged or compressed in a way Ilex can't read.
    func data(at path: String) throws -> Data? {
        guard let entry = entries[path] else { return nil }
        let header = entry.localHeaderOffset
        guard header + 30 <= bytes.count, Self.u32(bytes, header) == 0x0403_4B50 else { throw ReadError.damaged(path) }
        let start = header + 30 + Int(Self.u16(bytes, header + 26)) + Int(Self.u16(bytes, header + 28))
        guard start + entry.compressedSize <= bytes.count else { throw ReadError.damaged(path) }
        let stored = bytes.subdata(in: bytes.startIndex + start..<bytes.startIndex + start + entry.compressedSize)
        let contents: Data
        switch entry.method {
        case 0:
            contents = stored
        case 8:
            contents = try Self.inflate(stored, size: entry.uncompressedSize, path: path)
        default:
            throw ReadError.unsupported("compression method \(entry.method)")
        }
        guard Self.crc32(contents) == entry.crc32 else { throw ReadError.damaged(path) }
        return contents
    }

    // MARK: - Helpers

    private static func inflate(_ data: Data, size: Int, path: String) throws -> Data {
        guard size > 0 else { return Data() }
        var output = Data(count: size)
        let written = output.withUnsafeMutableBytes { destination in
            data.withUnsafeBytes { source in
                compression_decode_buffer(destination.bindMemory(to: UInt8.self).baseAddress!, size,
                                          source.bindMemory(to: UInt8.self).baseAddress!, data.count,
                                          nil, COMPRESSION_ZLIB)
            }
        }
        guard written == size else { throw ReadError.damaged(path) }
        return output
    }

    private static let crcTable: [UInt32] = (0..<256).map { index in
        var value = UInt32(index)
        for _ in 0..<8 {
            value = value & 1 == 1 ? 0xEDB8_8320 ^ (value >> 1) : value >> 1
        }
        return value
    }

    /// The zip (IEEE) CRC-32 of some bytes.
    static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFF_FFFF
        data.withUnsafeBytes { buffer in
            for byte in buffer {
                crc = crcTable[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8)
            }
        }
        return crc ^ 0xFFFF_FFFF
    }

    private static func u16(_ data: Data, _ offset: Int) -> UInt16 {
        UInt16(data[data.startIndex + offset]) | UInt16(data[data.startIndex + offset + 1]) << 8
    }

    private static func u32(_ data: Data, _ offset: Int) -> UInt32 {
        UInt32(u16(data, offset)) | UInt32(u16(data, offset + 2)) << 16
    }
}
