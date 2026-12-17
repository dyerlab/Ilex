//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreePhotoSection.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import PhotosUI
import SwiftData
import SwiftUI
import UIKit

/// The Photo section of the tree form: the tree's one photo, with take, choose and remove.
struct TreePhotoSection: View {
    @Environment(\.modelContext) private var modelContext
    let tree: Tree
    @State private var isShowingCamera = false
    @State private var libraryItem: PhotosPickerItem?
    @State private var isProcessing = false
    @State private var isConfirmingRemoval = false
    @State private var failedToLoad = false

    var body: some View {
        Section("Photo") {
            if let photo = tree.photo {
                TreePhotoImage(photo: photo)
                    .listRowInsets(EdgeInsets())
            }
            if isProcessing {
                ProgressView("Preparing photo…")
            }
            if CameraPicker.isAvailable {
                Button(tree.photo == nil ? "Take Photo" : "Retake Photo", systemImage: "camera") {
                    isShowingCamera = true
                }
            }
            PhotosPicker(selection: $libraryItem, matching: .images) {
                Label("Choose from Library", systemImage: "photo.on.rectangle")
            }
            if tree.photo != nil {
                Button("Remove Photo", systemImage: "trash", role: .destructive) {
                    isConfirmingRemoval = true
                }
            }
        }
        .disabled(isProcessing)
        .sheet(isPresented: $isShowingCamera) {
            CameraPicker { image in
                guard let data = image.jpegData(compressionQuality: 1) else { return }
                Task { await store(data) }
            }
            .ignoresSafeArea()
        }
        .onChange(of: libraryItem) { _, item in
            guard let item else { return }
            libraryItem = nil
            Task {
                guard let data = try? await item.loadTransferable(type: Data.self) else {
                    failedToLoad = true
                    return
                }
                await store(data)
            }
        }
        .confirmationDialog("Remove this photo?", isPresented: $isConfirmingRemoval, titleVisibility: .visible) {
            Button("Remove Photo", role: .destructive) {
                tree.removePhoto(in: modelContext)
            }
        }
        .alert("Couldn't use that photo", isPresented: $failedToLoad) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try taking or choosing it again.")
        }
    }

    private func store(_ data: Data) async {
        isProcessing = true
        defer { isProcessing = false }
        guard let jpeg = await PhotoProcessor.storedJPEG(from: data) else {
            failedToLoad = true
            return
        }
        tree.setPhoto(jpeg, in: modelContext)
    }
}

// MARK: - Previews

#Preview("With Photo") {
    let container = ModelContainerFactory.makePreview()
    Form {
        TreePhotoSection(tree: Tree.previewSample(in: container))
    }
    .modelContainer(container)
}

#Preview("No Photo") {
    Form {
        TreePhotoSection(tree: Tree(treeNumber: 4))
    }
    .modelContainer(ModelContainerFactory.makeInMemory())
}
