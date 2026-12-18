//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Tree+Samples.swift
//  Ilex
//
//  Sample values are made up but realistic, so previews show real-looking rows.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData
import UIKit

extension Tree {
    /// Values for one sample tree.
    private struct SampleValues {
        let latitude: Double
        let longitude: Double
        let sex: TreeSex?
        let dbh: Double?
        let leavesCollected: Int
        let seedsCollected: Int
        let notes: String?
        /// Leaves per branch unit; each leaf is a list of `key` or `key=count` labels.
        let branchLeaves: [(unit: String, leaves: [[String]])]
    }

    /// Collector initials used on the sample trees.
    private static let sampleCollector = "RD"
    /// Collector ID used on the sample trees and labels.
    static let sampleCollectorID = "00000000-0000-0000-0000-0000000000AB"
    /// Typical reported accuracy of a good phone fix, in metres.
    private static let sampleAccuracy = 4.5
    /// Typical spread of 20 s of readings, in metres.
    private static let sampleSpread = 2.1
    /// Readings in a full 20 s capture at 1 Hz.
    private static let sampleReadings = 20

    private static let sampleValues: [SampleValues] = [
        SampleValues(latitude: 37.5485, longitude: -77.4530, sex: .female, dbh: 18.5,
                     leavesCollected: 20, seedsCollected: 12, notes: "Heavy fruit set on the south side.",
                     branchLeaves: [("N", [["none"], ["mine=2"], ["mine=1", "chewing"]]),
                                    ("E", [["none", "fungal"], ["mine_opened=1"], ["chewing"]])]),
        SampleValues(latitude: 37.5492, longitude: -77.4511, sex: .male, dbh: 31.0,
                     leavesCollected: 20, seedsCollected: 0, notes: nil,
                     branchLeaves: [("S", [["none"], ["unsure"], ["puncture", "none"]])]),
        SampleValues(latitude: 37.5478, longitude: -77.4547, sex: nil, dbh: nil,
                     leavesCollected: 15, seedsCollected: 0, notes: "No flowers yet; check sex in spring.",
                     branchLeaves: []),
    ]

    /// Inserts three sample trees, with scored leaves, for previews and tests.
    ///
    /// - Parameter context: Context to insert into.
    static func insertSamples(into context: ModelContext) {
        for (index, value) in sampleValues.enumerated() {
            let tree = Tree(treeNumber: index + 1, collector: sampleCollector, collectorID: sampleCollectorID,
                            protocolVersion: 1)
            tree.latitude = value.latitude
            tree.longitude = value.longitude
            tree.horizontalAccuracy = sampleAccuracy
            tree.positionSpread = sampleSpread
            tree.sampleCountGPS = sampleReadings
            tree.sex = value.sex
            tree.dbh = value.dbh
            tree.leavesCollected = value.leavesCollected
            tree.seedsCollected = value.seedsCollected
            tree.notes = value.notes
            context.insert(tree)
            if index == 0, let photo = samplePhotoData() {
                tree.setPhoto(photo, in: context)
            }
            for (unit, leaves) in value.branchLeaves {
                let branch = tree.branch(for: unit, in: context)
                for labels in leaves {
                    let leaf = branch.addLeaf(in: context)
                    for entry in labels {
                        applySampleLabel(entry, to: leaf, in: context)
                    }
                }
            }
        }
    }

    /// Applies one `key` or `key=count` sample label.
    private static func applySampleLabel(_ entry: String, to leaf: Leaf, in context: ModelContext) {
        let parts = entry.split(separator: "=")
        guard let key = parts.first, let spec = leaf.samplingProtocol.label(String(key)) else { return }
        if spec.kind == .count {
            let count = parts.dropFirst().first.flatMap { Int($0) } ?? 1
            leaf.setCount(spec, to: count, by: sampleCollectorID, in: context)
        } else {
            leaf.toggle(spec, by: sampleCollectorID, in: context)
        }
    }

    /// A drawn stand-in for a tree photo, so previews don't need a bundled image.
    private static func samplePhotoData() -> Data? {
        let size = CGSize(width: 1200, height: 900)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.systemGreen.withAlphaComponent(0.35).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let symbol = UIImage(systemName: "tree.fill")?
                .withTintColor(.systemGreen, renderingMode: .alwaysOriginal)
            symbol?.draw(in: CGRect(x: 400, y: 200, width: 400, height: 500))
        }
        return image.jpegData(compressionQuality: PhotoProcessor.jpegQuality)
    }

    /// The first sample tree in a preview store.
    ///
    /// - Parameter container: A container built by `ModelContainerFactory.makePreview()`.
    /// - Returns: Sample tree number 1.
    @MainActor
    static func previewSample(in container: ModelContainer) -> Tree {
        let descriptor = FetchDescriptor<Tree>(sortBy: [SortDescriptor(\.treeNumber)])
        guard let tree = try? container.mainContext.fetch(descriptor).first else {
            fatalError("The preview store has no sample trees.")
        }
        return tree
    }
}
