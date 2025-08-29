//
//  UserDefaultsManager.swift
//  Drive With Me!
//
//  Created by Aiden Mathew on 8/9/25.
//

import SwiftUI
import Combine

import CoreLocation

struct Stop: Identifiable, Codable {
    let id: UUID
    var latitude: Double
    var longitude: Double
    var name: String?
    var address: String?
    var symbol: String
    var colorComponents: [CGFloat] // store RGBA components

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

    init(id: UUID = UUID(), location: CLLocation, name: String? = nil, address: String? = nil, symbol: String = "mappin.and.ellipse", color: Color = .blue) {
        self.id = id
        self.latitude = location.coordinate.latitude
        self.longitude = location.coordinate.longitude
        self.name = name
        self.address = address
        self.symbol = symbol

        // Extract RGBA components from Color
        let uiColor = UIColor(color)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        self.colorComponents = [red, green, blue, alpha]
    }
}

class
WatchUserDefaultsManager: ObservableObject {
    private let sharedDefaults = UserDefaults(suiteName: "group.aiden.DriveWithMe")!

    @Published var drivingGoal: Int {
        didSet {
            sharedDefaults.set(drivingGoal, forKey: "drivingGoal")
            
        }
    }

    @Published var minutesRecorded: Int {
        didSet {
            sharedDefaults.set(minutesRecorded, forKey: "minutesRecorded")
            //WCSessionManager.shared.sendData(["minutesRecorded": minutesRecorded])
        }
    }

    @Published var FirstTimeUser: Bool {
        didSet {
            sharedDefaults.set(FirstTimeUser, forKey: "FirstTimeUser")
        }
    }

    @Published var homeLocation: LocationItem? {
        didSet {
            if let encoded = try? JSONEncoder().encode(homeLocation) {
                sharedDefaults.set(encoded, forKey: "homeLocation")
            }
        }
    }
    @Published var latestDriveSnapshotData: Data? {
            didSet {
                if let data = latestDriveSnapshotData {
                    sharedDefaults.set(data, forKey: "latestDriveSnapshotData")
                } else {
                    sharedDefaults.removeObject(forKey: "latestDriveSnapshotData")
                }
            }
        }
    @Published var driveStartDate: Date {
        didSet {
            sharedDefaults.set(driveStartDate, forKey: "driveStartDate")
        }
    }
    @Published var Distance: String {
        didSet {
            sharedDefaults.set(Distance, forKey: "Distance")
        }
    }
    @Published var isRecording: Bool {
        didSet {
            sharedDefaults.set(isRecording, forKey: "isRecording")
        }
    }
    @Published var isPaused: Bool {
        didSet {
            sharedDefaults.set(isPaused, forKey: "isPaused")
        }
    }
    @Published var stops: [Stop] {
        didSet {
            if let encoded = try? JSONEncoder().encode(stops) {
                sharedDefaults.set(encoded, forKey: "stops")
            }
        }
    }
    init() {
        self.drivingGoal = sharedDefaults.integer(forKey: "drivingGoal")
        self.minutesRecorded = sharedDefaults.integer(forKey: "minutesRecorded")
        self.latestDriveSnapshotData = sharedDefaults.data(forKey: "latestDriveSnapshotData")
        
        if let data = sharedDefaults.data(forKey: "homeLocation"),
           let decoded = try? JSONDecoder().decode(LocationItem.self, from: data) {
            self.homeLocation = decoded
        } else {
            self.homeLocation = nil
        }

        if let data = sharedDefaults.data(forKey: "stops"),
           let decoded = try? JSONDecoder().decode([Stop].self, from: data) {
            self.stops = decoded
        } else {
            self.stops = []
        }
        if let date = sharedDefaults.object(forKey: "driveStartDate") as? Date {
            self.driveStartDate = date
        } else {
            self.driveStartDate = Date()
        }
        self.Distance = sharedDefaults.string(forKey: "Distance") ?? ""
        self.isRecording = sharedDefaults.bool(forKey: "isRecording")
        self.isPaused = sharedDefaults.bool(forKey: "isPaused")
        if sharedDefaults.object(forKey: "FirstTimeUser") == nil {
            self.FirstTimeUser = true
            sharedDefaults.set(true, forKey: "FirstTimeUser")
            print("First launch → setting FirstTimeUser to true")
        } else {
            self.FirstTimeUser = sharedDefaults.bool(forKey: "FirstTimeUser")
            print("Subsequent launch → loaded FirstTimeUser as \(self.FirstTimeUser)")
        }
    }

    func getData(forKey key: String) -> Data? {
        sharedDefaults.data(forKey: key)
    }

    func setData(_ data: Data, forKey key: String) {
        sharedDefaults.set(data, forKey: key)
    }
}
