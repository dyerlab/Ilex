//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  BranchCardSection.swift
//  Ilex
//
//  Photographing the card is the main way leaves enter a branch: the photo is
//  processed straight away and its leaves are added, ready to label. Photos taken
//  earlier with the Camera app can be chosen from the library, several at once.
//  A photo that couldn't be processed is always kept, so it can be retried or
//  inspected; a processed one is kept only while "Keep card photos" is on.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PhotosUI
import SwiftData
import SwiftUI
import UIKit

/// The Card Photos section of a branch: take or choose photos of the card and cut out their leaves.
struct BranchCardSection: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage(SettingsKey.keepCardPhotos) private var keepCardPhotos = true
    let tree: Tree
    let unit: SamplingUnitSpec
    let card: CardSpec
    /// Called with the branch after a photo added leaves, to start labelling them.
    let leavesAdded: (Branch) -> Void
    @State private var isShowingCamera = false
    @State private var libraryItems: [PhotosPickerItem] = []
    @State private var progress: String?
    @State private var lastNote: String?

    var body: some View {
        Section {
            ForEach(tree.branch(for: unit.key)?.sortedPhotos ?? []) { photo in
                CardPhotoRow(photo: photo)
                    .contextMenu {
                        if photo.imageData != nil {
                            Button("Process Again", systemImage: "arrow.clockwise") {
                                reprocess(photo)
                            }
                        }
                    }
            }
            .onDelete(perform: deletePhotos)
            if let progress {
                ProgressView(progress)
            }
            if CameraPicker.isAvailable {
                Button("Photograph Card", systemImage: "camera.viewfinder") {
                    isShowingCamera = true
                }
            }
            PhotosPicker(selection: $libraryItems, matching: .images) {
                Label("Choose Card Photos", systemImage: "photo.on.rectangle")
            }
        } header: {
            Text("Card Photos")
        } footer: {
            VStack(alignment: .leading, spacing: Constants.rowLineSpacing) {
                if let lastNote {
                    Text(lastNote)
                        .fontWeight(.semibold)
                }
                Text("""
                    Leaves flat, upper side up, not touching, inside the corner guides. Shoot from straight \
                    above in shade or even light, no flash, with all four corner markers in view.
                    """)
            }
        }
        .disabled(progress != nil)
        .sheet(isPresented: $isShowingCamera) {
            CameraPicker { image in
                guard let data = image.jpegData(compressionQuality: 1) else { return }
                Task { await add([data]) }
            }
            .ignoresSafeArea()
        }
        .onChange(of: libraryItems) { _, items in
            guard !items.isEmpty else { return }
            libraryItems = []
            Task {
                var loaded: [Data] = []
                for item in items {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        loaded.append(data)
                    }
                }
                await add(loaded)
            }
        }
    }

    // MARK: - Actions

    private func add(_ photos: [Data]) async {
        let leavesBefore = tree.branch(for: unit.key)?.sortedLeaves.count ?? 0
        var notes: [String] = []
        for (index, data) in photos.enumerated() {
            progress = photos.count > 1
                ? String(localized: "Cutting out leaves (photo \(index + 1) of \(photos.count))…")
                : String(localized: "Cutting out leaves…")
            guard let jpeg = await PhotoProcessor.cardJPEG(from: data),
                  let result = await CardProcessor.process(jpeg, card: card) else {
                notes.append(String(localized: "A photo couldn't be read."))
                continue
            }
            let branch = tree.branch(for: unit.key, in: modelContext)
            let keep = keepCardPhotos || result.leaves.isEmpty
            branch.addCardPhoto(keep ? jpeg : nil, result: result, in: modelContext)
            notes.append(result.note)
        }
        progress = nil
        lastNote = notes.joined(separator: " ")
        if let branch = tree.branch(for: unit.key), branch.sortedLeaves.count > leavesBefore {
            leavesAdded(branch)
        }
    }

    private func reprocess(_ photo: BranchPhoto) {
        guard let data = photo.imageData, let branch = photo.branch else { return }
        let alreadyHadLeaves = photo.leavesFound > 0
        progress = String(localized: "Cutting out leaves…")
        Task {
            defer { progress = nil }
            guard let result = await CardProcessor.process(data, card: card) else { return }
            if alreadyHadLeaves {
                // Leaves from this photo are already on the branch; only update the record.
                lastNote = result.note
                return
            }
            branch.applyReprocessing(result, to: photo, in: modelContext)
            lastNote = result.note
            if !result.leaves.isEmpty {
                leavesAdded(branch)
            }
        }
    }

    private func deletePhotos(at offsets: IndexSet) {
        guard let branch = tree.branch(for: unit.key) else { return }
        let photos = branch.sortedPhotos
        for index in offsets {
            branch.removePhoto(photos[index], in: modelContext)
        }
        tree.removeBranchIfEmpty(branch, in: modelContext)
    }
}

/// One card photo: thumbnail and what processing found.
struct CardPhotoRow: View {
    let photo: BranchPhoto

    var body: some View {
        HStack {
            ThumbnailImage(data: photo.imageData)
            VStack(alignment: .leading, spacing: Constants.rowLineSpacing) {
                if photo.processedAt == nil {
                    Text("Not processed")
                } else {
                    Text("\(photo.leavesFound) leaves · \(photo.markersFound) of 4 markers")
                }
                if let note = photo.processingNote {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if photo.imageData == nil {
                    Text("Photo not kept")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
