//
//  UserDefaultsManager.swift
//  RideBuddy
//
//  Created by Aiden Mathew on 8/1/25.
//

import SwiftUI
import Combine

class UserDefaultsManager: ObservableObject {
    private let sharedDefaults = UserDefaults(suiteName: "group.aiden.DriveWithMe")!

    @Published var drivingGoal: Int {
        didSet {
            sharedDefaults.set(drivingGoal, forKey: "drivingGoal")
            WCSessionManager.shared.sendData(["drivingGoal": drivingGoal])
        }
    }

    @Published var minutesRecorded: Int {
        didSet {
            sharedDefaults.set(minutesRecorded, forKey: "minutesRecorded")
            WCSessionManager.shared.sendData(["minutesRecorded": minutesRecorded])
        }
    }

    @Published var FirstTimeUser: Bool {
        didSet {
            sharedDefaults.set(FirstTimeUser, forKey: "FirstTimeUser")
            WCSessionManager.shared.sendData(["FirstTimeUser": FirstTimeUser])
        }
    }

    @Published var homeLocation: LocationItem? {
        didSet {
            if let encoded = try? JSONEncoder().encode(homeLocation) {
                sharedDefaults.set(encoded, forKey: "homeLocation")
            }
            WCSessionManager.shared.sendData(["homeLocation": homeLocation])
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
