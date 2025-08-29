//
//  RideBuddyApp.swift
//  RideBuddy
//
//  Created by Aiden Mathew on 7/29/25.
//

import SwiftUI
import UserNotifications

@main
struct RideBuddyApp: App {
    @StateObject private var notificationManager: NotificationManager
    @StateObject private var userDefaultsManager: UserDefaultsManager
    @StateObject private var tripManager: TripDataManager
    @StateObject private var driveSessionManager: DriveSessionManager
    @StateObject private var driveDetectionManager: DriveDetectionManager
    
    let wcSessionManager = WCSessionManager.shared

    init() {

        let udManager = UserDefaultsManager()
        let driveManager = DriveSessionManager() //
        let detectionManager = DriveDetectionManager(sessionManager: driveManager)// wire it back

      
        _userDefaultsManager = StateObject(wrappedValue: udManager)
        _tripManager = StateObject(wrappedValue: TripDataManager(userDefaultsManager: udManager))
        _driveSessionManager = StateObject(wrappedValue: driveManager)
        _notificationManager = StateObject(wrappedValue: NotificationManager(driveSessionManager: driveManager))
        _driveDetectionManager = StateObject(wrappedValue: detectionManager)
        _ = WCSessionManager.shared.configure(userDefaultsManager: udManager, tripManager: tripManager, driveSessionManager: driveManager)
    }

    var body: some Scene {
        WindowGroup {
            let _ = WCSessionManager.shared
            Home()
                .environmentObject(userDefaultsManager)
                .environmentObject(tripManager)
                .environmentObject(driveSessionManager)
                .environmentObject(notificationManager)
                .environmentObject(driveDetectionManager)
                .onAppear {
                    print("first time user? \(userDefaultsManager.FirstTimeUser)")
                    driveDetectionManager.startMonitoring()
                }
                .fullScreenCover(isPresented: $userDefaultsManager.FirstTimeUser) {
                    NavigationStack {
                        Welcome()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color(.systemBackground))
                            .ignoresSafeArea()
                            .environmentObject(userDefaultsManager)
                    }
                }
                .onChange(of: driveSessionManager.isRecording) { isRecording in
                    if !isRecording {
                        driveDetectionManager.stopMonitoring()
                    }
                }
        }
    }
}
