//
//  WatchOS_Drive_With_Me_App.swift
//  WatchOS Drive With Me! Watch App
//
//  Created by Aiden Mathew on 8/8/25.
//

import SwiftUI

@main
struct WatchOS_Drive_With_Me__Watch_AppApp: App {
    @StateObject private var userDefaultsManager: WatchUserDefaultsManager
    @StateObject private var tripManager: TripDataManager
    init() {
        let udManager = WatchUserDefaultsManager()
        _userDefaultsManager = StateObject(wrappedValue: udManager)
        _tripManager = StateObject(wrappedValue: TripDataManager(userDefaultsManager: udManager))
        WatchSessionManager.shared.configure(userDefaultsManager: udManager,tripManager: tripManager)

    }
    
    
    var body: some Scene {
        WindowGroup {
            let _ = WatchSessionManager.shared
            NavigationStack{
                ZStack{
                    
                    Home()
                        .environmentObject(userDefaultsManager)
                        .environmentObject(tripManager)
                        .allowsHitTesting(!userDefaultsManager.FirstTimeUser)
                        .toolbar(userDefaultsManager.FirstTimeUser ? .hidden : .visible, for: .automatic)
                    
                    if userDefaultsManager.FirstTimeUser{
                        ZStack{
                            Color.black
                            ContinueSetupOniPhone(
                                shouldDismiss: Binding(
                                    get: { !userDefaultsManager.FirstTimeUser },
                                    set: { userDefaultsManager.FirstTimeUser = !$0 }
                                )
                            )
                            
                        }
                        .ignoresSafeArea(.all)
                    }
                    
                }
                .onOpenURL { url in
                                   if url.host == "startDrive" {
                                       WatchSessionManager.shared.sendInstantCommand(["startSession": true])
                                       print("🚗 Start Drive triggered from widget")
                                 
                                   }
                               }
         
                
            }
        }
    }
}
