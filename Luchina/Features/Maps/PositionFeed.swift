import CoreLocation
import Foundation
import UIKit

/// Reads the position again and again while a track or a guidance runs. Nothing is read before the user starts one of them.
@MainActor
final class PositionFeed: NSObject, CLLocationManagerDelegate {
    enum Event { case fix(Fix), heading(Double?), denied, imprecise }

    private let receive: (Event) -> Void
    private var manager: CLLocationManager?
    private var simulation: Task<Void, Never>?

    init(receive: @escaping (Event) -> Void) { self.receive = receive }

    func start(savesPower: Bool) {
        if let mode = SensorSimulation.mode { return simulate(mode) }
        let accuracy = savesPower ? kCLLocationAccuracyNearestTenMeters : kCLLocationAccuracyBest
        if let manager { return manager.desiredAccuracy = accuracy }
        let manager = CLLocationManager()
        self.manager = manager
        manager.desiredAccuracy = accuracy
        // The screen can rotate. By default, Core Location measures from the top of an upright iPhone.
        manager.headingBody = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        manager.activityType = .otherNavigation
        // iOS would stop the positions after a rest and would not start them again.
        manager.pausesLocationUpdatesAutomatically = false
        // The positions continue on a locked iPhone. With the permission for the use of the app, iOS always shows its sign for this.
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        // The system calls the delegate at once with the present permission.
        manager.delegate = self
    }

    func stop() {
        simulation?.cancel()
        manager?.stopUpdatingLocation()
        manager?.stopUpdatingHeading()
        manager?.delegate = nil
        (simulation, manager) = (nil, nil)
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        MainActor.assumeIsolated {
            guard let manager = self.manager else { return }
            switch manager.authorizationStatus {
            case .notDetermined: manager.requestWhenInUseAuthorization()
            case .authorizedAlways, .authorizedWhenInUse:
                if manager.accuracyAuthorization == .reducedAccuracy { receive(.imprecise) }
                manager.startUpdatingLocation()
                if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() }
            default: receive(.denied)
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let fixes = locations.filter { $0.horizontalAccuracy >= 0 && $0.timestamp.timeIntervalSinceNow > -60 }.map {
            Fix(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude, accuracy: $0.horizontalAccuracy, speed: $0.speed >= 0 ? $0.speed : nil, date: $0.timestamp)
        }
        MainActor.assumeIsolated { for fix in fixes { receive(.fix(fix)) } }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading heading: CLHeading) {
        let degrees = heading.headingAccuracy < 0 ? nil : heading.trueHeading >= 0 ? heading.trueHeading : heading.magneticHeading
        MainActor.assumeIsolated { receive(.heading(degrees)) }
    }

    /// The system tries again by itself. The screen shows after some seconds that there is no position.
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        if (error as? CLError)?.code == .denied { MainActor.assumeIsolated { receive(.denied) } }
    }

    /// `walk` goes 160 m to the east and back. All other values stay at one point.
    private func simulate(_ mode: String) {
        guard simulation == nil else { return }
        simulation = Task { [weak self] in
            var step = 0
            while !Task.isCancelled {
                guard let self else { return }
                if mode == "denied" { return receive(.denied) }
                let turn = step % 80
                let east = mode == "walk" ? Double(turn < 40 ? turn : 80 - turn) * 4 : 0
                receive(.fix(Fix(latitude: 42.5063, longitude: 1.5218 + east / 82_000, accuracy: 5, speed: nil, date: .now)))
                step += 1
                try? await Task.sleep(for: .milliseconds(mode == "walk" ? 300 : 1000))
            }
        }
    }
}
