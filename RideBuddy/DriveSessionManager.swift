//
//  DriveSessionManager.swift
//  Drive With Me!
//
//  Created by Aiden Mathew on 8/3/25.
//

import SwiftUI
import Foundation
import CoreLocation
import Combine
import UIKit
import MapKit
import ActivityKit



struct Stop: Identifiable, Codable {
    let id: UUID
    var latitude: Double
    var longitude: Double
    var name: String?
    var address: String?
    var symbol: String
    var colorComponents: [CGFloat]  // RGBA for color

    var location: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }

    var color: Color {
        Color(
            red: Double(colorComponents[0]),
            green: Double(colorComponents[1]),
            blue: Double(colorComponents[2]),
            opacity: Double(colorComponents[3])
        )
    }

    init(
        id: UUID = UUID(),
        location: CLLocation,
        name: String? = nil,
        address: String? = nil,
        symbol: String = "mappin.and.ellipse",
        color: Color = .blue
    ) {
        self.id = id
        self.latitude = location.coordinate.latitude
        self.longitude = location.coordinate.longitude
        self.name = name
        self.address = address
        self.symbol = symbol

        // Extract RGBA components from Color
        let uiColor = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        self.colorComponents = [r, g, b, a]
    }
}
class DriveSessionManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var elapsedTime: TimeInterval = 0
    @Published var pausedTime: TimeInterval = 0
    @Published var distanceTraveled: CLLocationDistance = 0
    @Published var isRecording = false
    @Published var isLocationAuthorized: Bool = false
    @Published var sessionRunning: Bool = false
    @Published var stops: [Stop] = []
    @Published var isFinished: Bool = false
    private let geocoder = CLGeocoder()
    private var timer: Timer?
    private var locationManager = CLLocationManager()
    private var lastLocation: CLLocation?
    private var liveActivity: Activity<DriveWithMeLiveActivitiesAttributes>?
    private var sessionStartTime: Date = Date()
    private var pauseTimer: Timer?
     //private var pauseStartTime: Date?

    

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest

        locationManager.allowsBackgroundLocationUpdates = true
        locationManager.pausesLocationUpdatesAutomatically = false

        locationManager.requestAlwaysAuthorization()

        // Initial authorization status
        isLocationAuthorized = Self.authorizationIsSufficient(status: locationManager.authorizationStatus)

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }

    func start() {
        guard !isRecording else { return } // Prevent duplicate sessions
        guard isLocationAuthorized else {
            print("Location access not granted.")
            return
        }

        isRecording = true
        WCSessionManager.shared.sendData(["isRecording": true])
        WCSessionManager.shared.sendData(["driveStartDate": Date()])
        sessionStartTime = Date()
        sessionStartTime = Date()

        let attributes = DriveWithMeLiveActivitiesAttributes(
            startTime: sessionStartTime, 
            name: "Drive Session"
        )
        let contentState = DriveWithMeLiveActivitiesAttributes.ContentState(
            totalMinutes: 0,
            distance: "0.0 mi",
            stops: []
        )

        do {
            liveActivity = try Activity<DriveWithMeLiveActivitiesAttributes>.request(
                attributes: attributes,
                contentState: contentState,
                pushType: nil
            )
            print("Live Activity started.")
        } catch {
            print("Failed to start Live Activity: \(error.localizedDescription)")
        }
        elapsedTime = 0
        distanceTraveled = 0
        lastLocation = nil
        isFinished = false
        stops = [] // Reset stops

        locationManager.startUpdatingLocation()
        startTimer()
        let milesString = String(format: "%.2f mi", distanceTraveled / 1609.34)
        WCSessionManager.shared.sendData(["Distance": milesString])
        sessionRunning = true
    }

    func pause() {
        locationManager.stopUpdatingLocation()
        stopTimer()
        startPauseTimer()
        
    }

    func resume() {
        guard isLocationAuthorized else {
            print("Location access not granted.")
            return
        }
        stopPauseTimer()
        isRecording = true
        locationManager.startUpdatingLocation()
        startTimer()
    }

    func stop() {
        pause()
        isRecording = false
        WCSessionManager.shared.sendData(["isRecording": false])
        sessionRunning = false
        isFinished = false
        if let liveActivity = liveActivity {
            Task {
                await liveActivity.end(dismissalPolicy: .immediate)
                print(" Live Activity ended.")
            }
            self.liveActivity = nil
        }
    }

    // MARK: - Location Delegate

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard isRecording, let newLocation = locations.last else { return }
        if let last = lastLocation {
            let distance = newLocation.distance(from: last)

            // Only update if the user moved at least ~10 meters
            if distance >= 10 {
                distanceTraveled += distance
                lastLocation = newLocation
                updateLiveActivity()
                let milesString = String(format: "%.2f mi", distanceTraveled / 1609.34)
                WCSessionManager.shared.sendData(["Distance": milesString])
                                                                                                                     
            }
        } else {
            lastLocation = newLocation
            addStop()
        }

        lastLocation = newLocation
    }
  

    func addStop() {
        guard let currentLocation = lastLocation else {
            print("🚨 addStop called but lastLocation is nil.")
            return
        }

        print("🛑 Adding stop at location: \(currentLocation.coordinate.latitude), \(currentLocation.coordinate.longitude)")

        var newStop = Stop(location: currentLocation)
        stops.append(newStop)
        print("attemping to send stops to watch")
        if let encodedStops = try? JSONEncoder().encode(self.stops) {
               WCSessionManager.shared.sendData(["stops": encodedStops])
            print("successfuly sent request to send to watch")
           }

        geocoder.reverseGeocodeLocation(currentLocation) { [weak self] placemarks, error in
            guard let self = self else { return }

            if let error = error {
                print("❌ Reverse geocode failed: \(error.localizedDescription)")
                return
            }

            guard let placemark = placemarks?.first else {
                print("❌ No placemarks found during reverse geocode.")
                return
            }

            guard let index = self.stops.firstIndex(where: { $0.id == newStop.id }) else {
                print("❌ Could not find newStop in stops array.")
                return
            }

            // Construct address from placemark
            let addressParts = [placemark.name, placemark.locality, placemark.administrativeArea, placemark.country].compactMap { $0 }
            newStop.address = addressParts.joined(separator: ", ")

            // Default name fallback if no POI name is found
            newStop.name = placemark.name ?? placemark.locality

            // Setup POI search
            let request = MKLocalSearch.Request()
            request.pointOfInterestFilter = .includingAll
            request.region = MKCoordinateRegion(center: currentLocation.coordinate,
                                                latitudinalMeters: 200,
                                                longitudinalMeters: 200)

            let search = MKLocalSearch(request: request)
            search.start { response, error in
                if let error = error {
                    print("❌ MKLocalSearch failed: \(error.localizedDescription)")
                }

                guard let response = response, !response.mapItems.isEmpty else {
                    print("ℹ️ MKLocalSearch returned no map items.")
                    DispatchQueue.main.async {
                        self.stops[index] = newStop
                        print("attemping to send stops to watch")
                        if let encodedStops = try? JSONEncoder().encode(self.stops) {
                               WCSessionManager.shared.sendData(["stops": encodedStops])
                            print("successfuly sent request to send to watch")
                           }
                    }
                    return
                }

                let mapItems = response.mapItems

                let closestItem = mapItems.min {
                    $0.placemark.location!.distance(from: currentLocation) <
                    $1.placemark.location!.distance(from: currentLocation)
                }

                if let item = closestItem {
                    if let poiName = item.name {
                        newStop.name = poiName // Overwrite with POI/business name
                    }

                    if let category = item.pointOfInterestCategory {
                        print("ℹ️ POI category found: \(category.rawValue)")
                        newStop.symbol = category.icon
                        let uiColor = UIColor(category.color)
                        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
                        newStop.colorComponents = [r, g, b, a]
                    }
                }

                DispatchQueue.main.async {
                    self.stops[index] = newStop
                    print("attemping to send stops to watch")
                    if let encodedStops = try? JSONEncoder().encode(self.stops) {
                           WCSessionManager.shared.sendData(["stops": encodedStops])
                        print("successfuly sent request to send to watch")
                       }
                }
            }
        }
        updateLiveActivity()
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        isLocationAuthorized = Self.authorizationIsSufficient(status: status)
    }

    private static func authorizationIsSufficient(status: CLAuthorizationStatus) -> Bool {
        return status == .authorizedAlways || status == .authorizedWhenInUse
    }

    // MARK: - App Lifecycle

    @objc private func appDidEnterBackground() {
        if isRecording {
            locationManager.startUpdatingLocation()
        }
    }

    @objc private func appWillEnterForeground() {
        if isRecording {
            locationManager.startUpdatingLocation()
        }
    }

    // MARK: - Timer Helpers

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            self.elapsedTime += 1
        }

        RunLoop.current.add(timer!, forMode: .common)
        updateLiveActivity()
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    private func startPauseTimer() {
        pauseTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            self.pausedTime += 1
        }
        RunLoop.current.add(pauseTimer!, forMode: .common)
    }

    private func stopPauseTimer() {
        pauseTimer?.invalidate()
        pauseTimer = nil
    }
    //MARK: Live Activity Helpers
    
    private func updateLiveActivity() {
        guard let liveActivity = liveActivity else { return }

        let totalMinutes = Int(elapsedTime / 60)
        let distanceInMiles = distanceTraveled / 1609.34

        let stopStates = stops.enumerated().map { index, stop in
            LiveStop(
                position: Int(stop.location.timestamp.timeIntervalSince(sessionStartTime) / 60),
                iconName: stop.symbol
            )
        }

        let contentState = DriveWithMeLiveActivitiesAttributes.ContentState(
            totalMinutes: totalMinutes,
            distance: String(format: "%.1f mi", distanceInMiles),
            stops: stopStates
        )

        Task {
            await liveActivity.update(using: contentState)
        }
    }

}
 

