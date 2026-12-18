//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ProtocolLibrary.swift
//  Ilex
//
//  Loads the protocol JSON files bundled with the app, named <id>-v<version>.json.
//  A broken or missing bundled protocol is a build mistake, so it stops the app
//  in development rather than letting leaves be labelled against nothing.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// The sampling protocols bundled with the app.
nonisolated enum ProtocolLibrary {
    /// Protocol family new trees use.
    static let currentID = "holly"
    /// Protocol version new trees use.
    static let currentVersion = 1
    /// Version describing the first field test's clean/miner/caterpillar/holes/other leaves.
    static let legacyHollyVersion = 0

    /// Every bundled protocol, loaded once.
    static let all: [SamplingProtocol] = loadBundled()

    /// The protocol new trees are sampled under.
    static var current: SamplingProtocol {
        guard let found = find(id: currentID, version: currentVersion) else {
            fatalError("The bundled protocol \(currentID)-v\(currentVersion).json is missing or invalid.")
        }
        return found
    }

    /// A bundled protocol by id and version.
    ///
    /// - Parameters:
    ///   - id: Protocol family.
    ///   - version: Version within the family.
    /// - Returns: The protocol, or `nil` if it isn't bundled.
    static func find(id: String, version: Int) -> SamplingProtocol? {
        all.first { $0.id == id && $0.version == version }
    }

    /// The protocol a tree was sampled under, falling back to the current one for an unknown pair.
    ///
    /// - Parameters:
    ///   - id: Protocol family stored on the tree.
    ///   - version: Version stored on the tree.
    /// - Returns: The matching protocol, or ``current``.
    static func resolve(id: String, version: Int) -> SamplingProtocol {
        find(id: id, version: version) ?? current
    }

    /// Decodes protocol JSON.
    ///
    /// - Parameter data: Contents of a protocol file.
    /// - Returns: The protocol.
    /// - Throws: A decoding error if the JSON doesn't describe a protocol.
    static func decode(_ data: Data) throws -> SamplingProtocol {
        try JSONDecoder().decode(SamplingProtocol.self, from: data)
    }

    private static func loadBundled() -> [SamplingProtocol] {
        let urls = Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? []
        return urls
            .filter { $0.lastPathComponent.contains("-v") }
            .compactMap { url in
                do {
                    return try decode(Data(contentsOf: url))
                } catch {
                    assertionFailure("Could not read protocol \(url.lastPathComponent): \(error)")
                    return nil
                }
            }
            .sorted { ($0.id, $0.version) < ($1.id, $1.version) }
    }
}
