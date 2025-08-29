//
//  TripDataManager.swift
//  RideBuddy
//
//  Created by Aiden Mathew on 7/31/25.
//

import Foundation
import Combine
import UIKit
import MapKit
// MARK: - Trip Data Model
// This struct represents a single trip and is designed to be easily saved
// and loaded using Codable. It now also conforms to Identifiable.
struct Trip: Codable, Identifiable, Equatable {
    let id: UUID
    let date: Date
    var minutes: Int
    var totalDistance: String
    var stops: [LocationItem]
    
    // We add a formatted date string for easier display
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}


// MARK: - Trip Data Manager
// This class handles the CRUD operations for saving and loading trip data
// to and from UserDefaults.
class TripDataManager: ObservableObject {
    // The key used to save and load the trip data in UserDefaults
    private static let tripsKey = "savedTrips"
    private let sharedDefaults = UserDefaults(suiteName: "group.aiden.DriveWithMe")!
    // The published property that will hold all the trips
    @Published var savedTrips: [Trip] = []
    private let userDefaultsManager: UserDefaultsManager

    init(userDefaultsManager: UserDefaultsManager) {
           self.userDefaultsManager = userDefaultsManager
           loadTrips()
       }
    // Loads all saved trips from UserDefaults.
    func loadTrips() {
        guard let savedData = sharedDefaults.data(forKey: TripDataManager.tripsKey) else {
            savedTrips = []
            return
        }
        
        do {
            let decodedTrips = try JSONDecoder().decode([Trip].self, from: savedData)
            savedTrips = decodedTrips
            print("All trip data loaded successfully. \(savedTrips.count) trips found.")
            updateSnapshotForLatestTrip()
            sendTripsToWatch()
            
        } catch {
            print("Failed to decode and load trip data: \(error.localizedDescription)")
            savedTrips = []
        }
    }
    
    // Saves a new Trip object to UserDefaults.
    func saveTrip(_ trip: Trip) {
        // Append the new trip to our array
        savedTrips.append(trip)
        
        // Save the entire array back to UserDefaults
        do {
            let encodedData = try JSONEncoder().encode(savedTrips)
            sharedDefaults.set(encodedData, forKey: TripDataManager.tripsKey)
            userDefaultsManager.minutesRecorded += trip.minutes
            print("Trip data saved successfully.")
            updateSnapshotForLatestTrip()
            sendTripsToWatch()
        } catch {
            print("Failed to encode and save trip data: \(error.localizedDescription)")
        }
    }
    
    // Deletes a specific trip from the array and saves the updated array.
    func deleteTrip(at index: Int) {
        let minutesToRemove = savedTrips[index].minutes
        savedTrips.remove(at: index)
        do {
            let encodedData = try JSONEncoder().encode(savedTrips)
            sharedDefaults.set(encodedData, forKey: TripDataManager.tripsKey)
            userDefaultsManager.minutesRecorded -= minutesToRemove
            print("Trip deleted successfully.")
            updateSnapshotForLatestTrip()
            sendTripsToWatch()
        } catch {
            print("Failed to encode and save trip data after deletion: \(error.localizedDescription)")
        }
    }
    // MARK: - Export Trips
    func exportTrips(to url: URL) throws {
        let data = try JSONEncoder().encode(savedTrips)
        try data.write(to: url)
        print("Exported trips to: \(url)")
    }

    // MARK: - Import Trips
    func importTrips(from url: URL, merge: Bool = true) throws {
        let data = try Data(contentsOf: url)
        let importedTrips = try JSONDecoder().decode([Trip].self, from: data)
        
        if merge {
            let newTrips = importedTrips.filter { !savedTrips.contains($0) }
            savedTrips.append(contentsOf: newTrips)
            print("Merged \(newTrips.count) new trips.")
        } else {
            savedTrips = importedTrips
            print("Replaced all trips with imported data.")
        }

        // Save to UserDefaults
        let encodedData = try JSONEncoder().encode(savedTrips)
        sharedDefaults.set(encodedData, forKey: TripDataManager.tripsKey)
        
        // Update total recorded minutes
        userDefaultsManager.minutesRecorded = savedTrips.reduce(0) { $0 + $1.minutes }
        updateSnapshotForLatestTrip()
        sendTripsToWatch()
    }
    
   
    private func updateSnapshotForLatestTrip() {
        guard let latestTrip = savedTrips.last else { return }

        generateMapSnapshot(for: latestTrip) { image in
            guard let image = image, let data = image.pngData() else { return }
            DispatchQueue.main.async {
                self.userDefaultsManager.latestDriveSnapshotData = data
            }
        }
    }
    func sendTripsToWatch() {
        do {
            let encodedData = try JSONEncoder().encode(savedTrips)
            let tripsJSONString = String(data: encodedData, encoding: .utf8)
            
            WCSessionManager.shared.sendData([
                "savedTrips": tripsJSONString ?? "[]"
            ])
            
        } catch {
            print("❌ Failed to encode trips for watch:", error.localizedDescription)
        }
    }
}


extension TripDataManager {
    func generateMapSnapshot(for trip: Trip, size: CGSize = CGSize(width: 300, height: 200), completion: @escaping (UIImage?) -> Void) {
        guard let start = trip.stops.first, let end = trip.stops.last else {
            completion(nil)
            return
        }

        let centerLat = (start.latitude + end.latitude) / 2
        let centerLon = (start.longitude + end.longitude) / 2
        let center = CLLocationCoordinate2D(latitude: centerLat, longitude: centerLon)

        let region = MKCoordinateRegion(center: center, span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1))

        let options = MKMapSnapshotter.Options()
        options.region = region
        options.size = size
        options.scale = UIScreen.main.scale

        let snapshotter = MKMapSnapshotter(options: options)
        snapshotter.start { snapshotOrNil, error in
            guard let snapshot = snapshotOrNil, error == nil else {
                print("Snapshot error: \(String(describing: error))")
                completion(nil)
                return
            }

            UIGraphicsBeginImageContextWithOptions(size, true, 0)
            snapshot.image.draw(at: .zero)

            let pinImage = UIImage(systemName: "mappin.circle.fill")?.withTintColor(.red, renderingMode: .alwaysOriginal)

            func point(for coordinate: CLLocationCoordinate2D) -> CGPoint {
                snapshot.point(for: coordinate)
            }

            if let pin = pinImage {
                let startPoint = point(for: CLLocationCoordinate2D(latitude: start.latitude, longitude: start.longitude))
                pin.draw(at: CGPoint(x: startPoint.x - pin.size.width / 2, y: startPoint.y - pin.size.height / 2))

                let endPoint = point(for: CLLocationCoordinate2D(latitude: end.latitude, longitude: end.longitude))
                pin.draw(at: CGPoint(x: endPoint.x - pin.size.width / 2, y: endPoint.y - pin.size.height / 2))
            }

            let finalImage = UIGraphicsGetImageFromCurrentImageContext()
            UIGraphicsEndImageContext()

            completion(finalImage)
        }
    }
}
