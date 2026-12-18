//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ExportPackager.swift
//  Ilex
//
//  Zips with NSFileCoordinator's .forUploading option, which produces a zip of a
//  folder with no third-party library. The coordinator's zip is only valid inside
//  its block, so it is copied out before the block returns.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Writes an export snapshot to disk and zips it.
nonisolated enum ExportPackager {
    /// Name of the working folder in the temporary directory; emptied at the start of each export.
    static let workingFolderName = "IlexExport"

    /// Writes the folder and its zip.
    ///
    /// - Parameters:
    ///   - snapshot: Contents to write.
    ///   - workingFolder: Folder to build in, emptied first; the shared one in the temporary directory by default.
    /// - Returns: The zip's location in the working folder.
    /// - Throws: A file-system error if writing fails, or `ExportError.zipFailed` if zipping fails.
    @concurrent
    static func writeZip(_ snapshot: ExportSnapshot, in workingFolder: URL? = nil) async throws -> URL {
        let fileManager = FileManager.default
        let workingFolder = workingFolder ?? fileManager.temporaryDirectory
            .appending(path: workingFolderName, directoryHint: .isDirectory)
        try? fileManager.removeItem(at: workingFolder)

        let folder = workingFolder.appending(path: snapshot.folderName, directoryHint: .isDirectory)
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(snapshot.treesCSV.utf8).write(to: folder.appending(path: "trees.csv"))
        try Data(snapshot.branchesCSV.utf8).write(to: folder.appending(path: "branches.csv"))
        try Data(snapshot.leavesCSV.utf8).write(to: folder.appending(path: "leaves.csv"))
        try Data(snapshot.labelsCSV.utf8).write(to: folder.appending(path: "labels.csv"))
        try Data(snapshot.cardsCSV.utf8).write(to: folder.appending(path: "cards.csv"))
        for photo in snapshot.photos {
            let subfolder = folder.appending(path: photo.folder, directoryHint: .isDirectory)
            try fileManager.createDirectory(at: subfolder, withIntermediateDirectories: true)
            try photo.data.write(to: subfolder.appending(path: photo.fileName))
        }

        let zipURL = workingFolder.appending(path: snapshot.folderName + ".zip")
        var coordinationError: NSError?
        var copyError: (any Error)?
        NSFileCoordinator().coordinate(readingItemAt: folder,
                                       options: .forUploading,
                                       error: &coordinationError) { tempZip in
            do {
                try fileManager.copyItem(at: tempZip, to: zipURL)
            } catch {
                copyError = error
            }
        }
        if let error = coordinationError ?? copyError {
            throw error
        }
        guard fileManager.fileExists(atPath: zipURL.path()) else { throw ExportError.zipFailed }
        return zipURL
    }
}
