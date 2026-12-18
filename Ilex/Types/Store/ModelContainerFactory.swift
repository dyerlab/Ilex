//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  ModelContainerFactory.swift
//  Ilex
//
//  Sync stays off until build step 8 adds the iCloud capability and entitlements;
//  the container identifier is permanent once created in the developer portal.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

/// Builds the SwiftData containers used by the app, previews and tests.
enum ModelContainerFactory {
    /// CloudKit container identifier, matching the bundle ID. Permanent once created in the developer portal.
    static let cloudKitContainerID = "iCloud.com.rodneydyer.Ilex"
    /// Whether the on-disk store syncs with the user's private iCloud database.
    static let cloudSyncEnabled = false

    /// The app's one on-disk container, shared by the app's scenes and its App Intents.
    static let shared = makeShared()

    /// The app's on-disk store.
    ///
    /// - Returns: A container using the current schema and migration plan.
    private static func makeShared() -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV2.self)
        let database: ModelConfiguration.CloudKitDatabase = cloudSyncEnabled ? .private(cloudKitContainerID) : .none
        let configuration = ModelConfiguration("Ilex",
                                               schema: schema,
                                               cloudKitDatabase: database)
        do {
            return try ModelContainer(for: schema,
                                      migrationPlan: IlexMigrationPlan.self,
                                      configurations: configuration)
        } catch {
            // Without a store the app can't do anything useful; failing loudly beats silently losing data.
            fatalError("Could not open the Ilex data store: \(error)")
        }
    }

    /// An empty in-memory store for previews and tests.
    ///
    /// - Returns: A container that never touches disk or iCloud.
    static func makeInMemory() -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV2.self)
        let configuration = ModelConfiguration(schema: schema,
                                               isStoredInMemoryOnly: true,
                                               cloudKitDatabase: .none)
        do {
            let container = try ModelContainer(for: schema, configurations: configuration)
            // Nothing to save to disk, and an autosave observer outliving a test's container crashes the
            // host app when the scene resigns active mid-run.
            container.mainContext.autosaveEnabled = false
            return container
        } catch {
            fatalError("Could not create the in-memory store: \(error)")
        }
    }

    /// An in-memory store holding the sample trees, for SwiftUI previews.
    ///
    /// - Returns: A container with the sample trees and their leaf scores inserted.
    static func makePreview() -> ModelContainer {
        let container = makeInMemory()
        Tree.insertSamples(into: container.mainContext)
        return container
    }
}
