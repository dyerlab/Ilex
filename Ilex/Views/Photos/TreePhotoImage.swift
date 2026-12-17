//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreePhotoImage.swift
//  Ilex
//
//  Decodes off the main thread and keyed on the photo's id, so scrolling the form
//  never stalls on a JPEG decode.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI
import UIKit

/// Displays a stored tree photo, decoding it asynchronously.
struct TreePhotoImage: View {
    let photo: TreePhoto
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: Constants.photoMaximumHeight)
            }
        }
        .clipShape(.rect(cornerRadius: Constants.photoCornerRadius))
        .frame(maxHeight: Constants.photoMaximumHeight)
        .accessibilityLabel(Text("Photo of the tree"))
        .task(id: photo.id) {
            guard let data = photo.imageData, let decoded = UIImage(data: data) else { return }
            image = await decoded.byPreparingForDisplay()
        }
    }
}

// MARK: - Previews

#Preview {
    let container = ModelContainerFactory.makePreview()
    if let photo = Tree.previewSample(in: container).photo {
        TreePhotoImage(photo: photo)
            .padding()
            .modelContainer(container)
    }
}
