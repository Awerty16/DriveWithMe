//
//  Permissions.swift
//  Drive With Me!
//
//  Created by Aiden Mathew on 8/4/25.
//

import SwiftUI
import CoreLocation
import UserNotifications
import CoreMotion

struct Permissions: View {
    @EnvironmentObject var userDefaultsManager: UserDefaultsManager
    @State private var showSetGoals = false
    @State private var isLocationGranted = false
    @State private var isNotificationsGranted = false
    @State private var isMotionGranted = false

    private let locationManager = CLLocationManager()
    private let locationDelegate = LocationDelegate()
    private let motionActivityManager = CMMotionActivityManager()

    var body: some View {
        NavigationStack {
            VStack {
                headerSection

                List {
                    permissionRow(
                        icon: "location.circle",
                        title: "Location",
                        subtitle: "Used to log trips and detect driving.",
                        granted: isLocationGranted
                    ) {
                        requestLocationPermission()
                    }

                    permissionRow(
                        icon: "bell.circle",
                        title: "Notifications",
                        subtitle: "We'll remind you to record and log your trips.",
                        granted: isNotificationsGranted
                    ) {
                        requestNotificationPermission()
                    }

                    permissionRow(
                        icon: "figure.walk.circle",
                        title: "Motion & Fitness",
                        subtitle: "Used to detect motion types like driving.",
                        granted: isMotionGranted
                    ) {
                        requestMotionPermission()
                    }
                }

                Spacer()

                Button {
                    showSetGoals = true
                } label: {
                    Text("Continue")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(.white)
                        .frame(height: 55)
                        .background(.blue)
                        .cornerRadius(50)
                }
                .padding()
            }
            .onAppear {
                locationManager.delegate = locationDelegate
                locationDelegate.onAuthChange = { status in
                    DispatchQueue.main.async {
                        isLocationGranted = status == .authorizedAlways
                    }
                }

                checkPermissionStatus()
            }
            .navigationDestination(isPresented: $showSetGoals) {
                FinishSetup()
                    .environmentObject(userDefaultsManager)
            }
        }
    }

    // MARK: - UI Components

    var headerSection: some View {
        VStack(alignment: .leading) {
            HStack {
                Image(systemName: "hand.raised.fill")
                    .font(.system(size: 100))
                    .foregroundStyle(.blue)
                Spacer()
            }

            Text("Accept")
                .font(.system(size: 50))
                .fontWeight(.heavy)

            Text("Permissions")
                .font(.system(size: 50))
                .fontWeight(.heavy)
                .foregroundStyle(.blue)
        }
        .padding()
    }

    func permissionRow(icon: String, title: String, subtitle: String, granted: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 30))
                .foregroundStyle(.blue)

            VStack(alignment: .leading) {
                Text(title)
                    .fontWeight(.semibold)

                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            Spacer()

            Button {
                action()
            } label: {
                Image(systemName: granted ? "checkmark.circle.fill" : "plus.circle")
                    .font(.system(size: 25))
                    .foregroundStyle(granted ? .green : .blue)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 5)
    }

    // MARK: - Permissions Logic

    func checkPermissionStatus() {
        let locationStatus = CLLocationManager.authorizationStatus()
        isLocationGranted = locationStatus == .authorizedAlways
        checkNotificationStatus()
        checkMotionPermission()
    }

    func checkNotificationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                isNotificationsGranted = settings.authorizationStatus == .authorized
            }
        }
    }

    func checkMotionPermission() {
        if CMMotionActivityManager.isActivityAvailable() {
            motionActivityManager.queryActivityStarting(from: Date(), to: Date(), to: .main) { _, error in
                DispatchQueue.main.async {
                    isMotionGranted = (error == nil)
                }
            }
        } else {
            isMotionGranted = false
        }
    }

    func requestLocationPermission() {
        let currentStatus = CLLocationManager.authorizationStatus()

        if currentStatus == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        } else if currentStatus == .authorizedWhenInUse {
            locationManager.requestAlwaysAuthorization()
        } else if currentStatus == .denied {
            openAppSettings()
        }
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                checkNotificationStatus()
            }
        }
    }

    func requestMotionPermission() {
        checkMotionPermission()
    }

    func openAppSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString),
           UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - Location Delegate

class LocationDelegate: NSObject, CLLocationManagerDelegate {
    var onAuthChange: ((CLAuthorizationStatus) -> Void)?

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        onAuthChange?(status)
    }
}
#Preview {
    NavigationStack {
        Permissions()
            .environmentObject(UserDefaultsManager())
    }
}
