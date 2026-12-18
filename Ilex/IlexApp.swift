//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  IlexApp.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftData
import SwiftUI

/// App entry point: the shared SwiftData container and navigator, also used by App Intents.
@main
struct IlexApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(AppNavigator.shared)
        }
        .modelContainer(ModelContainerFactory.shared)
    }
}
