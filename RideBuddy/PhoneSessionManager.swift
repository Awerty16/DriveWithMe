//
//  PhoneSessionManager.swift
//  Drive With Me!
//
//  Created by Aiden Mathew on 8/9/25.
//


import WatchConnectivity

class WCSessionManager: NSObject, WCSessionDelegate {
    static let shared = WCSessionManager()
    private var tripManager: TripDataManager?
    private var userDefaultsManager: UserDefaultsManager?
    private var driveSessionManager: DriveSessionManager?
    private let sharedDefaults = UserDefaults(suiteName: "group.aiden.DriveWithMe")!
    func configure(userDefaultsManager: UserDefaultsManager, tripManager: TripDataManager,driveSessionManager:DriveSessionManager) {
        self.userDefaultsManager = userDefaultsManager
        self.tripManager = tripManager
        self.driveSessionManager = driveSessionManager
    }
    private override init() {
        super.init()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
    }

    //  Called when watch sends data
    func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        print("📩 Received instant command:", message)

        if let addStop = message["addStop"] as? Bool {
            DispatchQueue.main.async {
                self.driveSessionManager?.addStop()
            }
        }
        if let pause = message["pause"] as? Bool {
            DispatchQueue.main.async {
                pause ? self.driveSessionManager?.pause() : self.driveSessionManager?.resume()
            }
        }
        if let finish = message["finish"] as? Bool {
            DispatchQueue.main.async {
                self.driveSessionManager?.addStop()
                self.driveSessionManager?.isFinished = true
            }
        }
        if let startSession = message["startSession"] as? Bool {
            self.driveSessionManager?.start()
        }
    }

    // Called when session state changes (new device, reconnected, etc.)
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        print("iPhone WCSession activation: \(activationState.rawValue)")
    }

    //  Required for iPhone side to handle multiple watches
    func sessionDidBecomeInactive(_ session: WCSession) {
        print("WCSession became inactive")
    }

    func sessionDidDeactivate(_ session: WCSession) {
        WCSession.default.activate()
    }
    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String : Any]) {
        print("📥 Received application context from Watch:", applicationContext.keys)
        
  
        if let tripData = applicationContext["allTrips"] as? Data {
            do {
                let receivedTrips = try JSONDecoder().decode([Trip].self, from: tripData)
                print("✅ Decoded \(receivedTrips.count) trips from Watch")

                // Merge only trips not already saved
                let newTrips = receivedTrips.filter { trip in
                    !(tripManager?.savedTrips.contains(trip) ?? false)
                }
                
                tripManager?.savedTrips.append(contentsOf: newTrips)
                print("Merged \(newTrips.count) new trips.")

                // Save to shared defaults
                let encodedData = try JSONEncoder().encode(tripManager?.savedTrips)
                sharedDefaults.set(encodedData, forKey: "savedTrips")
                userDefaultsManager?.minutesRecorded = (tripManager?.savedTrips.reduce(0) { $0 + $1.minutes })!
               
                print("✅ Successfully saved trips from Watch")
            } catch {
                print("❌ Failed to decode trips:", error.localizedDescription)
            }
        }
        
        // Handle a bool if present
        if let RestoreInfo = applicationContext["RestoreInfo"] as? Bool {
            print("📥 Received RestoreInfo:", RestoreInfo)
            sendData(["FirstTimeUser" : userDefaultsManager?.FirstTimeUser])
            
        }
        if let addStop = applicationContext["addStop"] as? Bool {
            print("📥 Received addStop:", addStop)
            DispatchQueue.main.async{
                self.driveSessionManager?.addStop()
            }
        }
        if let pause = applicationContext["pause"] as? Bool {
            print("📥 Received pause:", pause)
            DispatchQueue.main.async{
                if pause{
                    self.driveSessionManager?.pause()
                }else{
                    self.driveSessionManager?.resume()
                }
            }
        }
        if let finish = applicationContext["Finish"] as? Bool {
            print("📥 Received finish:", finish)
            DispatchQueue.main.async{
          
                self.driveSessionManager?.addStop()
                self.driveSessionManager?.isFinished = true
            }
        }
        if let startSession = applicationContext["startSession"] as? Bool {
            print("📥 Received startSession:", startSession)
            self.driveSessionManager?.start()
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
}

