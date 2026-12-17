//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LocationCapture.swift
//  Ilex
//
//  Runs in the background while the tree form is open, stopping by itself once it
//  has enough usable readings. Uses CLLocationManager rather than
//  CLLocationUpdate.liveUpdates because live updates pause when the phone is
//  stationary, which is exactly when we're standing at a tree. The manager is
//  created on the main thread, so delegate callbacks arrive there and can assume
//  main-actor isolation.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreLocation
import Foundation
import Observation

/// Collects GPS readings until it has a target number of usable ones, then averages them.
@Observable
final class LocationCapture: NSObject, CLLocationManagerDelegate {
    /// Where the capture is in its life cycle.
    enum Phase: Equatable {
        /// Not started.
        case idle
        /// Waiting for the user to answer the permission prompt.
        case waitingForPermission
        /// Location access is denied or restricted.
        case denied
        /// Access is granted but Precise Location is off, so fixes are kilometres out.
        case preciseLocationOff
        /// Collecting readings.
        case capturing
        /// Finished; `nil` when no reading was usable.
        case finished(AveragedPosition?)
    }

    /// Default number of usable readings to average.
    static let defaultTargetReadings = 20
    /// Worst horizontal accuracy accepted into the average, in metres.
    static let maximumAccuracy = 20.0

    /// Current phase.
    private(set) var phase: Phase = .idle
    /// Every reading received since the capture started, usable or not.
    private(set) var readings: [GPSReading] = []
    /// Number of usable readings that ends the capture.
    private(set) var targetReadings = defaultTargetReadings

    @ObservationIgnored private var startedAt = Date.distantPast
    // Created on first use so that SwiftUI re-initialising a view's @State doesn't build managers it throws away.
    @ObservationIgnored private lazy var manager: CLLocationManager = {
        let manager = CLLocationManager()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = kCLDistanceFilterNone
        manager.activityType = .other
        manager.pausesLocationUpdatesAutomatically = false
        return manager
    }()

    // MARK: - Live figures

    /// True while readings are being collected.
    var isCapturing: Bool {
        phase == .capturing
    }

    /// Running average of the usable readings so far.
    var currentAverage: AveragedPosition? {
        AveragedPosition(readings: readings, since: startedAt, maximumAccuracy: Self.maximumAccuracy)
    }

    /// Number of readings that pass the filters.
    var usableReadingCount: Int {
        readings.filter { $0.isUsable(since: startedAt, maximumAccuracy: Self.maximumAccuracy) }.count
    }

    /// Reported accuracy of the latest reading, usable or not, in metres.
    var latestAccuracy: Double? {
        readings.last?.horizontalAccuracy
    }

    // MARK: - Control

    /// Starts a capture, asking for permission first if needed.
    ///
    /// - Parameter target: Number of usable readings to collect before finishing.
    func start(targetReadings target: Int = defaultTargetReadings) {
        targetReadings = target
        switch manager.authorizationStatus {
        case .notDetermined:
            phase = .waitingForPermission
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            phase = .denied
        default:
            beginCapturing()
        }
    }

    /// Ends the capture now and averages what has been collected.
    ///
    /// - Returns: The average, or `nil` if nothing usable was collected or no capture was running.
    @discardableResult
    func finish() -> AveragedPosition? {
        guard isCapturing else { return nil }
        manager.stopUpdatingLocation()
        let average = currentAverage
        phase = .finished(average)
        return average
    }

    /// Stops everything without producing a result.
    func cancel() {
        manager.stopUpdatingLocation()
        phase = .idle
    }

    private func beginCapturing() {
        guard manager.accuracyAuthorization == .fullAccuracy else {
            phase = .preciseLocationOff
            return
        }
        readings = []
        startedAt = .now
        phase = .capturing
        manager.startUpdatingLocation()
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let newReadings = locations.map(GPSReading.init)
        MainActor.assumeIsolated {
            guard isCapturing else { return }
            readings.append(contentsOf: newReadings)
            if usableReadingCount >= targetReadings {
                finish()
            }
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        MainActor.assumeIsolated {
            guard phase == .waitingForPermission else { return }
            switch self.manager.authorizationStatus {
            case .notDetermined:
                break
            case .denied, .restricted:
                phase = .denied
            default:
                beginCapturing()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        // Transient "location unknown" errors are normal while the GPS warms up; the capture keeps going.
    }
}
