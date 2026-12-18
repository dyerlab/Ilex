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
