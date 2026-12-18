//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LandCoverService.swift
//  Ilex
//
//  Land cover around a point from the MRLC GeoServer (USGS NLCD) over OGC WCS
//  2.0.1. The request box is snapped to NLCD's 30 m grid, so the returned cells
//  line up with the box and need no georeferencing tags. Results are cached as
//  JSON in Caches (not the database): they can always be fetched again, and the
//  system may clear them when space is short.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Fetches and caches the land cover around trees.
actor LandCoverService {
    /// The app-wide service.
    static let shared = LandCoverService()

    /// Radii offered in Settings, in metres.
    nonisolated static let radiusOptions: [Double] = [100, 250, 500, 1000]
    /// Default radius in metres.
    nonisolated static let defaultRadius = 250.0
    /// Name of the data product shown with results.
    nonisolated static let product = "NLCD 2021"

    private static let endpoint = URL(string: "https://www.mrlc.gov/geoserver/ows")!
    private static let coverageID = "mrlc_download__NLCD_2021_Land_Cover_L48"
    /// Upper-left corner of the CONUS grid, EPSG:5070 metres.
    private static let gridOrigin = (x: -2_493_045.0, y: 3_310_005.0)
    /// Lower-right corner of the CONUS grid.
    private static let gridEnd = (x: 2_342_655.0, y: 177_285.0)
    private static let cellSize = 30.0
    private static let timeout: TimeInterval = 60

    /// Why land cover couldn't be fetched.
    enum FetchError: LocalizedError {
        case outsideCoverage
        case server(String)

        var errorDescription: String? {
            switch self {
            case .outsideCoverage: String(localized: "NLCD covers the lower 48 states only.")
            case .server(let message): String(localized: "The land-cover service didn't answer: \(message)")
            }
        }
    }

    private let session: URLSession
    private let cacheDirectory: URL
    private var memory: [String: LandCoverComposition] = [:]

    /// Creates a service.
    ///
    /// - Parameters:
    ///   - session: Session for requests.
    ///   - cacheDirectory: Folder for cached results; defaults to Caches/LandCover.
    init(session: URLSession = .shared, cacheDirectory: URL? = nil) {
        self.session = session
        self.cacheDirectory = cacheDirectory
            ?? URL.cachesDirectory.appending(path: "LandCover", directoryHint: .isDirectory)
    }

    // MARK: - Lookups

    /// The cached composition for a point, without going to the network.
    func cached(latitude: Double, longitude: Double, radius: Double) -> LandCoverComposition? {
        let key = Self.key(latitude: latitude, longitude: longitude, radius: radius)
        if let hit = memory[key] { return hit }
        guard let data = try? Data(contentsOf: fileURL(key)),
              let stored = try? JSONDecoder().decode(LandCoverComposition.self, from: data) else { return nil }
        memory[key] = stored
        return stored
    }

    /// The composition for a point, from the cache or the land-cover service.
    ///
    /// - Parameters:
    ///   - latitude: Degrees north.
    ///   - longitude: Degrees east.
    ///   - radius: Circle radius in metres.
    /// - Returns: The land cover within the circle.
    /// - Throws: `FetchError` or a URL error.
    func composition(latitude: Double, longitude: Double, radius: Double) async throws -> LandCoverComposition {
        if let hit = cached(latitude: latitude, longitude: longitude, radius: radius) { return hit }
        let center = AlbersProjection.project(latitude: latitude, longitude: longitude)
        guard let box = Self.box(around: center, radius: radius) else { throw FetchError.outsideCoverage }
        var request = URLRequest(url: Self.requestURL(for: box))
        request.timeoutInterval = Self.timeout
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw FetchError.server("HTTP \(http.statusCode)")
        }
        guard let raster = try? ByteTIFF(data: data) else {
            throw FetchError.server(Self.exceptionText(in: data) ?? String(localized: "unreadable reply"))
        }
        let result = LandCoverComposition.within(raster, originX: box.minX, originY: box.maxY,
                                                 cellSize: Self.cellSize, center: center, radius: radius,
                                                 product: Self.product)
        store(result, key: Self.key(latitude: latitude, longitude: longitude, radius: radius))
        return result
    }

    /// Removes every cached result.
    func clearCache() {
        memory = [:]
        try? FileManager.default.removeItem(at: cacheDirectory)
    }

    // MARK: - Request

    /// A grid-aligned box covering the circle, or `nil` outside the grid.
    nonisolated static func box(around center: (x: Double, y: Double), radius: Double)
        -> (minX: Double, maxX: Double, minY: Double, maxY: Double)? {
        guard center.x - radius >= gridOrigin.x, center.x + radius <= gridEnd.x,
              center.y - radius >= gridEnd.y, center.y + radius <= gridOrigin.y else { return nil }
        let minX = gridOrigin.x + ((center.x - radius - gridOrigin.x) / cellSize).rounded(.down) * cellSize
        let maxX = gridOrigin.x + ((center.x + radius - gridOrigin.x) / cellSize).rounded(.up) * cellSize
        let maxY = gridOrigin.y - ((gridOrigin.y - center.y - radius) / cellSize).rounded(.down) * cellSize
        let minY = gridOrigin.y - ((gridOrigin.y - center.y + radius) / cellSize).rounded(.up) * cellSize
        return (minX, maxX, minY, maxY)
    }

    /// The WCS GetCoverage request for a box.
    nonisolated static func requestURL(for box: (minX: Double, maxX: Double, minY: Double, maxY: Double)) -> URL {
        func metres(_ value: Double) -> String { String(format: "%.0f", value) }
        var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "service", value: "WCS"),
            URLQueryItem(name: "version", value: "2.0.1"),
            URLQueryItem(name: "request", value: "GetCoverage"),
            URLQueryItem(name: "coverageId", value: coverageID),
            URLQueryItem(name: "subset", value: "X(\(metres(box.minX)),\(metres(box.maxX)))"),
            URLQueryItem(name: "subset", value: "Y(\(metres(box.minY)),\(metres(box.maxY)))"),
            URLQueryItem(name: "format", value: "image/tiff"),
        ]
        return components.url!
    }

    // MARK: - Cache

    private nonisolated static func key(latitude: Double, longitude: Double, radius: Double) -> String {
        String(format: "%.5f_%.5f_%.0f_%@", latitude, longitude, radius, product.replacingOccurrences(of: " ", with: ""))
    }

    private func fileURL(_ key: String) -> URL {
        cacheDirectory.appending(path: "\(key).json")
    }

    private func store(_ composition: LandCoverComposition, key: String) {
        memory[key] = composition
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(composition) {
            try? data.write(to: fileURL(key), options: .atomic)
        }
    }

    private nonisolated static func exceptionText(in data: Data) -> String? {
        guard let text = String(data: data, encoding: .utf8),
              let start = text.range(of: "<ows:ExceptionText>"),
              let end = text.range(of: "</ows:ExceptionText>", range: start.upperBound..<text.endIndex) else { return nil }
        return String(text[start.upperBound..<end.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
