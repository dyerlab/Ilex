//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Tree+Photos.swift
//  Ilex
//
//  The app takes one photo per tree for now, but the model keeps a to-many
//  relationship so more can be allowed later without a schema change.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

extension Tree {
    /// Photos in the order they were taken.
    var sortedPhotos: [TreePhoto] {
        (photos ?? []).sorted { $0.createdAt < $1.createdAt }
    }

    /// The tree's photo, if it has one.
    var photo: TreePhoto? {
        sortedPhotos.first
    }

    /// Replaces the tree's photo.
    ///
    /// - Parameters:
    ///   - jpegData: Downscaled JPEG from `PhotoProcessor`.
    ///   - context: Context that owns the tree.
    func setPhoto(_ jpegData: Data, in context: ModelContext) {
        deletePhotos(in: context)
        let photo = TreePhoto(imageData: jpegData)
        context.insert(photo)
        photo.tree = self
        touch()
    }

    /// Deletes the tree's photo.
    ///
    /// - Parameter context: Context that owns the tree.
    func removePhoto(in context: ModelContext) {
        deletePhotos(in: context)
        touch()
    }

    private func deletePhotos(in context: ModelContext) {
        for photo in photos ?? [] {
            context.delete(photo)
        }
        photos = []
    }
}
