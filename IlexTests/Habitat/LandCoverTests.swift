//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LandCoverTests.swift
//  IlexTests
//
//  The fixture is a real reply from the MRLC GeoServer for a 250 m box around
//  37.54 N, 77.44 W (downtown Richmond). Expected values were worked out
//  separately in Python from the same file.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import PresentationZenCore
import Testing
@testable import Ilex

/// Tests the projection, TIFF reading, circle counts and fits behind the land-cover charts.
struct LandCoverTests {
    private final class BundleToken {}

    private let richmond = (latitude: 37.54, longitude: -77.44)

    private func fixture() throws -> Data {
        let url = try #require(Bundle(for: BundleToken.self).url(forResource: "nlcd-richmond-250m", withExtension: "tif"))
        return try Data(contentsOf: url)
    }

    @Test func albersMatchesReferenceValues() {
        let point = AlbersProjection.project(latitude: richmond.latitude, longitude: richmond.longitude)
        #expect(abs(point.x - 1_614_135.002) < 0.01)
        #expect(abs(point.y - 1_769_392.422) < 0.01)
        let origin = AlbersProjection.project(latitude: 23, longitude: -96)
        #expect(abs(origin.x) < 1e-6 && abs(origin.y) < 1e-6)
    }

    @Test func requestBoxSnapsToTheNLCDGrid() throws {
        let center = AlbersProjection.project(latitude: richmond.latitude, longitude: richmond.longitude)
        let box = try #require(LandCoverService.box(around: center, radius: 250))
        #expect(box.minX == 1_613_865 && box.maxX == 1_614_405)
        #expect(box.minY == 1_769_115 && box.maxY == 1_769_655)
        let url = LandCoverService.requestURL(for: box).absoluteString
        #expect(url.contains("subset=X(1613865,1614405)"))
        #expect(url.contains("subset=Y(1769115,1769655)"))
    }

    @Test func pointsOutsideTheLower48AreRefused() {
        let honolulu = AlbersProjection.project(latitude: 21.3, longitude: -157.8)
        #expect(LandCoverService.box(around: honolulu, radius: 250) == nil)
    }

    @Test func readsTheServicesTiledTIFF() throws {
        let raster = try ByteTIFF(data: try fixture())
        #expect(raster.width == 18 && raster.height == 18)
        #expect(raster[0, 0] == 23)
        #expect(raster[2, 17] == 22)
        #expect(Set(raster.cells) == [22, 23, 24])
    }

    @Test func readsAStrippedLittleEndianTIFF() throws {
        let raster = try ByteTIFF(data: Self.strippedTIFF(width: 3, height: 2, cells: [11, 41, 42, 81, 82, 90]))
        #expect(raster.width == 3 && raster.height == 2)
        #expect(raster.cells == [11, 41, 42, 81, 82, 90])
        #expect(raster[1, 1] == 82)
    }

    @Test func countsOnlyCellsInsideTheCircle() throws {
        let raster = try ByteTIFF(data: try fixture())
        let center = AlbersProjection.project(latitude: richmond.latitude, longitude: richmond.longitude)
        let composition = LandCoverComposition.within(raster, originX: 1_613_865, originY: 1_769_655, cellSize: 30,
                                                       center: center, radius: 250, product: "NLCD 2021")
        #expect(composition.cellCounts == [24: 196, 23: 20])
        #expect(composition.totalCells == 216)
        #expect(abs(composition.fraction(of: .developed) - 1) < 1e-9)
        #expect(composition.fraction(of: .forest) == 0)
        #expect(composition.classesByShare.first?.landCover.code == 24)
    }

    @Test func noDataCellsAreLeftOut() throws {
        let raster = try ByteTIFF(data: Self.strippedTIFF(width: 2, height: 1, cells: [41, 250]))
        let composition = LandCoverComposition.within(raster, originX: 0, originY: 30, cellSize: 30,
                                                      center: (30, 15), radius: 100, product: "test")
        #expect(composition.cellCounts == [41: 1])
        #expect(composition.fraction(of: .forest) == 1)
    }

    @Test func compositionSurvivesTheCache() throws {
        let original = LandCoverComposition(radius: 250, product: "NLCD 2021", cellCounts: [41: 10, 81: 5],
                                            fetchedAt: Date(timeIntervalSince1970: 1_000))
        let decoded = try JSONDecoder().decode(LandCoverComposition.self, from: JSONEncoder().encode(original))
        #expect(decoded == original)
    }

    @Test func cachedResultsAreServedWithoutTheNetwork() async throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        let service = LandCoverService(cacheDirectory: folder)
        #expect(await service.cached(latitude: 1, longitude: 2, radius: 250) == nil)
        // Outside the grid fails before any request is made.
        await #expect(throws: LandCoverService.FetchError.self) {
            try await service.composition(latitude: 1, longitude: 2, radius: 250)
        }
        try? FileManager.default.removeItem(at: folder)
    }

    @MainActor @Test func chartTablesPutSexesInOrderAndSkipMissingValues() {
        func datum(_ sex: TreeSex?, herbivory: Double?, forest: Int) -> TreeDatum {
            TreeDatum(id: UUID(), label: "T", sex: sex, labelledLeaves: 5, herbivory: herbivory,
                      landCover: LandCoverComposition(radius: 250, product: "NLCD 2021",
                                                      cellCounts: [41: forest, 24: 10 - forest], fetchedAt: .now))
        }
        let data = [datum(nil, herbivory: 0.5, forest: 5), datum(.male, herbivory: nil, forest: 2),
                    datum(.male, herbivory: 0.2, forest: 8), datum(.female, herbivory: 0.4, forest: 3)]
        let strip = TreeDatum.stripTable(data) { $0.herbivory }.plotRows
        #expect(strip.map(\.x.stringValue) == [TreeSex?.some(.female), .some(.male), .none].map(\.displayTitle))
        let scatter = TreeDatum.scatterTable(data, gradient: .forest).plotRows
        #expect(scatter.map(\.xDouble) == [0.3, 0.8, 0.5])
        #expect(scatter.map(\.y) == [0.4, 0.2, 0.5])
        #expect(scatter.map(\.series) == strip.map(\.x.stringValue))
    }

    @Test func everyGradientClassIsALegendClass() {
        for gradient in HabitatGradient.allCases {
            #expect(gradient.codes.allSatisfy { LandCoverClass.with(code: $0) != nil })
        }
        let grouped = HabitatGradient.allCases.flatMap(\.codes)
        #expect(Set(grouped) == Set(LandCoverClass.all.map(\.code)))
        #expect(grouped.count == LandCoverClass.all.count)
    }

    /// A little-endian, single-strip, uncompressed 8-bit TIFF.
    static func strippedTIFF(width: Int, height: Int, cells: [UInt8]) -> Data {
        var bytes: [UInt8] = [0x49, 0x49, 42, 0, 8, 0, 0, 0]
        func u16(_ v: Int) -> [UInt8] { [UInt8(v & 0xFF), UInt8(v >> 8 & 0xFF)] }
        func u32(_ v: Int) -> [UInt8] { u16(v & 0xFFFF) + u16(v >> 16) }
        let entries: [(Int, Int, Int)] = [(256, 3, width), (257, 3, height), (258, 3, 8), (259, 3, 1),
                                          (262, 3, 3), (273, 4, 0), (277, 3, 1), (278, 3, height),
                                          (279, 4, cells.count)]
        let dataOffset = 8 + 2 + entries.count * 12 + 4
        bytes += u16(entries.count)
        for (tag, type, value) in entries {
            let v = tag == 273 ? dataOffset : value
            bytes += u16(tag) + u16(type) + u32(1) + (type == 3 ? u16(v) + [0, 0] : u32(v))
        }
        bytes += u32(0)
        bytes += cells
        return Data(bytes)
    }
}
