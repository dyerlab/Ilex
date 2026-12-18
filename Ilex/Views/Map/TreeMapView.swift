//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  TreeMapView.swift
//  Ilex
//
//  Uses standard Map controls and toolbar items so Liquid Glass comes from the
//  system, and runs the map edge to edge under the glass bars.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreLocation
import MapKit
import SwiftData
import SwiftUI

/// Home screen: the user's position and a marker for every located tree.
struct TreeMapView: View {
    @Query(sort: \Tree.treeNumber) private var trees: [Tree]
    @State private var camera: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var selectedTreeID: PersistentIdentifier?
    @State private var permissionManager = CLLocationManager()
    @AppStorage(SettingsKey.mapAppearance) private var appearance = MapAppearance.standard
    let addTree: () -> Void
    let openTree: (Tree) -> Void
    let showList: () -> Void
    let showExport: () -> Void
    let showSettings: () -> Void

    // MARK: - Body

    var body: some View {
        Map(position: $camera, selection: $selectedTreeID) {
            UserAnnotation()
            ForEach(locatedTrees) { tree in
                Marker(tree.label, systemImage: "tree.fill", coordinate: tree.coordinate)
                    .tint(.green)
                    .tag(tree.persistentModelID)
            }
        }
        .mapStyle(appearance.mapStyle)
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapScaleView()
        }
        .ignoresSafeArea()
        .navigationTitle("Ilex")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // Labelled with the style it switches to, so the icon says what a tap will do.
                Button(appearance.toggled.title, systemImage: appearance.toggled.systemImage) {
                    appearance = appearance.toggled
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Tree List", systemImage: "list.bullet", action: showList)
            }
            ToolbarItem(placement: .topBarTrailing) {
                // Less-used actions live in an overflow menu so the bar stays short.
                Menu("More", systemImage: "ellipsis") {
                    Button("Export", systemImage: "square.and.arrow.up", action: showExport)
                    Button("Settings", systemImage: "gearshape", action: showSettings)
                }
            }
            ToolbarItem(placement: .bottomBar) {
                Button(action: addTree) {
                    Label("Add Tree", systemImage: "plus")
                        .labelStyle(.titleAndIcon)
                }
                .buttonStyle(.glassProminent)
            }
        }
        .onChange(of: selectedTreeID) { _, newValue in
            guard let newValue, let tree = trees.first(where: { $0.persistentModelID == newValue }) else { return }
            selectedTreeID = nil
            openTree(tree)
        }
        .onAppear {
            if permissionManager.authorizationStatus == .notDetermined {
                permissionManager.requestWhenInUseAuthorization()
            }
        }
    }

    private var locatedTrees: [Tree] {
        trees.filter(\.hasLocation)
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        TreeMapView(addTree: {}, openTree: { _ in }, showList: {}, showExport: {}, showSettings: {})
    }
    .modelContainer(ModelContainerFactory.makePreview())
}
