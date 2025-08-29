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
    private let userDefaultsManager: WatchUserDefaultsManager

    init(userDefaultsManager: WatchUserDefaultsManager) {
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
          //  updateSnapshotForLatestTrip()
            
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
         //   updateSnapshotForLatestTrip()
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
        //    updateSnapshotForLatestTrip()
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
        //updateSnapshotForLatestTrip()
    }
    
   
 
}


