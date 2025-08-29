//
//  WatchSessionManager.swift
//  Drive With Me!
//
//  Created by Aiden Mathew on 8/9/25.
//


import WatchConnectivity
import Combine

class WatchSessionManager: NSObject, WCSessionDelegate, ObservableObject {
    static let shared = WatchSessionManager()
    @Published var minutesRecorded = 0
    @Published var drivingGoal = 0
    @Published var firstTimeUser = true
    @Published var homeLocation:LocationItem?
    @Published var tripsJSONString: [Trip] = []
    private let sharedDefaults = UserDefaults(suiteName: "group.aiden.DriveWithMe")!
    private var userDefaultsManager: WatchUserDefaultsManager?
    private var tripManager: TripDataManager?
    
    
    func configure(userDefaultsManager: WatchUserDefaultsManager, tripManager: TripDataManager) {
        self.userDefaultsManager = userDefaultsManager
        self.tripManager = tripManager
    }
    override init() {
        super.init()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
    }

    func sendTrips(_ trips: [Trip]) {
           do {
               let data = try JSONEncoder().encode(trips)
               try WCSession.default.updateApplicationContext(["allTrips": data])
               print("📤 Sent \(trips.count) trips to iPhone via applicationContext")
           } catch {
               print("❌ Failed to send trips:", error.localizedDescription)
           }
       }
    func sendData(_ data: [String: Any]) {
        do {
            try WCSession.default.updateApplicationContext(data)
            print("📤 Updated application context with data:", data)
        } catch {
            print("❌ Failed to update application context:", error.localizedDescription)
        }
    }
    //  Called when phone sends data
    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String : Any]) {
        DispatchQueue.main.async {
            if let minutes = applicationContext["minutesRecorded"] as? Int {
                self.minutesRecorded = minutes
                print(" Received minutesRecorded via application context: \(minutes)")
                self.userDefaultsManager?.minutesRecorded = minutes
                
            }
            if let goal = applicationContext["drivingGoal"] as? Int {
                self.drivingGoal = goal
                print(" Received drivingGoal via application context: \(goal)")
                self.userDefaultsManager?.drivingGoal = goal
            }
            if let firstTimeUser = applicationContext["FirstTimeUser"] as? Bool {
                self.firstTimeUser = firstTimeUser
                print(" Received firstTimeUser via application context: \(firstTimeUser)")
                self.userDefaultsManager?.FirstTimeUser = firstTimeUser
            }
            if let tripsJSONString = applicationContext["savedTrips"] as? String,
               let tripsData = tripsJSONString.data(using: .utf8) {
                let trips = try? JSONDecoder().decode([Trip].self, from: tripsData)
                self.tripManager?.savedTrips = trips ?? []
                if let encodedData = try? JSONEncoder().encode(trips) {
                    self.sharedDefaults.set(encodedData, forKey: "savedTrips")
                    self.userDefaultsManager?.minutesRecorded = (self.tripManager?.savedTrips.reduce(0) { $0 + $1.minutes })!
                    print("sucessfully saved")
                }
            }
    
            if let homeLocation = applicationContext["homeLocation"] as? LocationItem {
                self.homeLocation = homeLocation
                print(" Received homeLocation via application context: \(homeLocation)")
                if let encoded = try? JSONEncoder().encode(homeLocation) {
                    self.sharedDefaults.set(encoded, forKey: "homeLocation")
                }
            }
            if let distance = applicationContext["Distance"] as? String {
                       print(" Received distance: \(distance)")
                self.userDefaultsManager?.Distance = distance
                   }
                   
                   // Recording state updates
                   if let isRecording = applicationContext["isRecording"] as? Bool {
                       print("Recording state changed: \(isRecording)")
                       self.userDefaultsManager?.isRecording = isRecording
                       if (isRecording==false) {
                          // userDefaultsManager?.Dr
                       }
                   }
                   
                   // Drive start date updates
                   if let startDate = applicationContext["driveStartDate"] as? Date {
                       print("Drive start date received: \(startDate)")
                       self.userDefaultsManager?.driveStartDate = startDate
                   }
            if let stopsData = applicationContext["stops"] as? Data {
                        do {
                            let decodedStops = try JSONDecoder().decode([Stop].self, from: stopsData)
                            print("📥 Received \(decodedStops.count) stops from iPhone")
                            
                            // Update your WatchUserDefaultsManager or local state here
                            DispatchQueue.main.async {
                                       self.userDefaultsManager?.stops = decodedStops
                                   }
                            
                        
                        } catch {
                            print("❌ Failed to decode stops: \(error.localizedDescription)")
                        }
                    }
        }
    }
    
    func sendInstantCommand(_ command: [String: Any]) {
        if WCSession.default.isReachable {
            WCSession.default.sendMessage(command, replyHandler: nil) { error in
                print("❌ Failed to send instant command: \(error.localizedDescription)")
            }
        } else {
            print("⚠️ Phone not reachable, queuing instead")
            try? WCSession.default.updateApplicationContext(command)
        }
    }

    // Required on WatchOS to know activation status
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        if let error = error {
            print("Watch WCSession activation error: \(error.localizedDescription)")
        } else {
            print("Watch WCSession activated with state: \(activationState.rawValue)")
        }
    }
    
  
}
