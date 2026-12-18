//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Branch+Photos.swift
//  Ilex
//
//  A card photo's leaves are added to the branch as soon as it is processed. The
//  photo itself is only needed again to re-run a better cut-out, so it can be
//  dropped (kept as a record without image data) whenever storage matters.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreGraphics
import Foundation
import SwiftData

extension Branch {
    /// Card photos in the order they were taken.
    var sortedPhotos: [BranchPhoto] {
        (photos ?? []).sorted { $0.createdAt < $1.createdAt }
    }

    /// Stores a processed card photo and adds its leaves after the branch's existing ones.
    ///
    /// - Parameters:
    ///   - imageData: The photo as stored (JPEG), or `nil` to keep only the record.
    ///   - result: What processing found.
    ///   - context: Context to insert into.
    /// - Returns: The new photo record.
    @discardableResult
    func addCardPhoto(_ imageData: Data?, result: CardProcessor.Result, in context: ModelContext) -> BranchPhoto {
        let photo = BranchPhoto(imageData: imageData, pixelsPerMM: result.pixelsPerMM)
        record(result, on: photo)
        context.insert(photo)
        photo.branch = self
        addLeaves(result.leaves, from: photo, in: context)
        touch()
        return photo
    }

    /// Re-runs processing results on a photo that found no leaves before, adding the leaves it finds now.
    ///
    /// - Parameters:
    ///   - photo: The photo, which must belong to this branch.
    ///   - result: What processing found this time.
    ///   - context: Context to insert into.
    func applyReprocessing(_ result: CardProcessor.Result, to photo: BranchPhoto, in context: ModelContext) {
        record(result, on: photo)
        if !result.leaves.isEmpty {
            addLeaves(result.leaves, from: photo, in: context)
        }
        touch()
    }

    /// Deletes a card photo; leaves already cut from it stay.
    ///
    /// - Parameters:
    ///   - photo: Photo to delete.
    ///   - context: Context that owns it.
    func removePhoto(_ photo: BranchPhoto, in context: ModelContext) {
        photos?.removeAll { $0.persistentModelID == photo.persistentModelID }
        context.delete(photo)
        touch()
    }

    // MARK: - Re-extracting

    /// Two leaves from the same photo whose centres are closer than this are the same leaf, in millimetres.
    nonisolated static let sameLeafDistanceMM = 10.0

    /// Leaves cut from card photos, as opposed to ones added by hand.
    var cutOutLeaves: [Leaf] {
        sortedLeaves.filter { $0.photoID != nil }
    }

    /// Card photos whose image is still stored, so leaves can be cut from them again.
    var reprocessablePhotos: [BranchPhoto] {
        sortedPhotos.filter { $0.imageData != nil }
    }

    /// Deletes every leaf cut from a card photo, with its labels; leaves added by hand stay.
    ///
    /// - Parameter context: Context that owns the leaves.
    /// - Returns: How many leaves were deleted.
    @discardableResult
    func deleteCutOuts(in context: ModelContext) -> Int {
        let cutOuts = cutOutLeaves
        for leaf in cutOuts {
            removeLeaf(leaf, in: context)
        }
        return cutOuts.count
    }

    /// Adds the leaves a fresh cut of a photo finds that the branch doesn't already have from it.
    ///
    /// A cut leaf matches an existing one from the same photo when their centres are within
    /// ``sameLeafDistanceMM``, so labelled leaves are kept and only deleted or never-added ones return.
    ///
    /// - Parameters:
    ///   - result: What processing found this time.
    ///   - photo: The photo, which must belong to this branch.
    ///   - context: Context to insert into.
    /// - Returns: How many leaves were added.
    @discardableResult
    func addMissingLeaves(_ result: CardProcessor.Result, from photo: BranchPhoto, in context: ModelContext) -> Int {
        record(result, on: photo)
        let existing = sortedLeaves
            .filter { $0.photoID == photo.id }
            .compactMap { $0.outline.flatMap(Self.centroid(ofOutline:)) }
        let missing = result.leaves.filter { cut in
            guard let centre = Self.centroid(ofOutline: cut.outlineJSON) else { return true }
            return !existing.contains { hypot($0.x - centre.x, $0.y - centre.y) < Self.sameLeafDistanceMM }
        }
        addLeaves(missing, from: photo, in: context)
        touch()
        return missing.count
    }

    /// Centre of an outline stored as JSON `[[x, y], …]`: the mean of its points.
    nonisolated static func centroid(ofOutline json: String) -> CGPoint? {
        guard let points = try? JSONDecoder().decode([[Double]].self, from: Data(json.utf8)),
              !points.isEmpty else { return nil }
        let pairs = points.filter { $0.count == 2 }
        guard !pairs.isEmpty else { return nil }
        let x = pairs.map { $0[0] }.reduce(0, +) / Double(pairs.count)
        let y = pairs.map { $0[1] }.reduce(0, +) / Double(pairs.count)
        return CGPoint(x: x, y: y)
    }

    // MARK: - Private

    private func record(_ result: CardProcessor.Result, on photo: BranchPhoto) {
        photo.markersFound = result.markersFound.count
        photo.leavesFound = result.leaves.count
        photo.pixelsPerMM = result.pixelsPerMM
        photo.processedAt = .now
        photo.processingNote = result.note
    }

    private func addLeaves(_ cutLeaves: [CardProcessor.CutLeaf], from photo: BranchPhoto, in context: ModelContext) {
        for cut in cutLeaves {
            let leaf = addLeaf(in: context)
            leaf.imageData = cut.imageData
            leaf.photoID = photo.id
            leaf.areaMM2 = cut.areaMM2
            leaf.outline = cut.outlineJSON
        }
    }
}
