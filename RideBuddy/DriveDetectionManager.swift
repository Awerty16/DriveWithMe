//
//  DriveDetectionManager.swift
//  Drive With Me!
//
//  Created by Aiden Mathew on 8/4/25.
//

import CoreMotion
import CoreLocation
import UserNotifications
import Combine

class DriveDetectionManager: NSObject, CLLocationManagerDelegate, ObservableObject {
    let objectWillChange = ObservableObjectPublisher()

    private let motionActivityManager = CMMotionActivityManager()
    private let locationManager = CLLocationManager()

    private var isDriving = false
    private var notificationSent = false
    private var lastMotionTimestamp: Date?
    private var inactivityTimer: Timer?
    private var lastMovementTime: Date?
    private var addStopNotified = false
    private var endTripNotified = false
    var sessionManager: DriveSessionManager

    init(sessionManager: DriveSessionManager) {
        self.sessionManager = sessionManager
        super.init()

        locationManager.delegate = self
        locationManager.activityType = .automotiveNavigation
        locationManager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        locationManager.allowsBackgroundLocationUpdates = true
        locationManager.pausesLocationUpdatesAutomatically = false
    }

    func startMonitoring() {
        print("🚗 Starting drive detection monitoring...")

        guard CMMotionActivityManager.isActivityAvailable() else {
            print("❌ Motion Activity is not available on this device.")
            return
        }

        let status = CLLocationManager.authorizationStatus()
        print("📍 Location auth status: \(status.rawValue)")

        if status != .authorizedAlways {
            print("⚠️ Requesting always-on location permission.")
            locationManager.requestAlwaysAuthorization()
            return
        }

        locationManager.startUpdatingLocation()

        motionActivityManager.startActivityUpdates(to: .main) { [weak self] activity in
            guard let self = self, let activity = activity else { return }
            DispatchQueue.main.async {
                print("📡 Motion activity update: walking=\(activity.walking), automotive=\(activity.automotive), cycling=\(activity.cycling), stationary=\(activity.stationary)")

                if activity.automotive {
                    self.lastMotionTimestamp = Date()

                    if !self.isDriving {
                        print("🚘 Detected automotive activity. Marking as driving.")
                        self.isDriving = true

                        if self.sessionManager.sessionRunning == false {
                            self.sendStartDrivingNotification()
                        }

                        self.startInactivityTimer()
                    }
                } else {
                    self.lastMotionTimestamp = Date()

                    if self.isDriving {
                        print("🛑 No longer automotive. Resetting driving flags.")
                        self.isDriving = false
                        self.stopInactivityTimer()
                    }

                    self.notificationSent = false
                }
            }
        }
    }

    func stopMonitoring() {
        print("🛑 Stopping drive detection monitoring.")
        locationManager.stopUpdatingLocation()
        motionActivityManager.stopActivityUpdates()
        stopInactivityTimer()
        isDriving = false
        notificationSent = false
    }

    private func startInactivityTimer() {
        stopInactivityTimer() // Reset if already running

        inactivityTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.checkInactivity()
        }
    }

    private func stopInactivityTimer() {
        inactivityTimer?.invalidate()
        inactivityTimer = nil
    }

    private func checkInactivity() {
        guard let lastMotion = lastMotionTimestamp, isDriving, sessionManager.sessionRunning else { return }

        let elapsed = Date().timeIntervalSince(lastMotion)

        if elapsed >= 420 { // 7 minutes
            sendStopReminderNotification()
            stopInactivityTimer()
        } else if elapsed >= 90 { // 1.5 minutes
            sendAddStopNotification()
        }
    }

    private func sendStartDrivingNotification() {
        guard !notificationSent else {
            print("🔕 Notification already sent. Skipping.")
            return
        }

        print("📣 Sending 'Start Drive Recording' notification.")
        notificationSent = true

        let content = UNMutableNotificationContent()
        content.title = "Start Drive Recording?"
        content.body = "We noticed you're driving. Want to start recording your trip?"
        content.sound = .default
        content.categoryIdentifier = "DRIVING_REMINDER"

        let request = UNNotificationRequest(identifier: "start_drive", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to add notification request: \(error)")
            } else {
                print("✅ Start recording notification scheduled.")
            }
        }
    }

    private func sendStopReminderNotification() {
        print("📣 Sending stop reminder notification.")

        let content = UNMutableNotificationContent()
        content.title = "You haven't moved in a while"
        content.body = "Do you want to end your trip?"
        content.sound = .default
        content.categoryIdentifier = "STOP_REMINDER"

        let request = UNNotificationRequest(
            identifier: "stop_reminder",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to schedule stop reminder notification: \(error)")
            } else {
                print("✅ Stop reminder notification scheduled.")
            }
        }
    }

    private func sendAddStopNotification() {
        print("📣 Sending add stop notification.")

        let content = UNMutableNotificationContent()
        content.title = "You haven't moved in a bit"
        content.body = "Do you want to add a stop?"
        content.sound = .default
        content.categoryIdentifier = "STOP_REMINDER"

        let request = UNNotificationRequest(
            identifier: "addstop_reminder",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to schedule add stop notification: \(error)")
            } else {
                print("✅ Add stop notification scheduled.")
            }
        }
    }

    // MARK: - CLLocationManagerDelegate
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }

        let speed = location.speed
        print("📍 Location update: lat=\(location.coordinate.latitude), lon=\(location.coordinate.longitude), speed=\(speed)")

        guard sessionManager.sessionRunning else {
            print("⛔ No active session. Ignoring location-based inactivity checks.")
            lastMovementTime = nil
            addStopNotified = false
            endTripNotified = false
            return
        }

        let isMoving = speed > 2.0 // Tweak threshold if needed

        if isMoving {
            if let last = lastMovementTime {
                let secondsStopped = Date().timeIntervalSince(last)
                if secondsStopped > 5 {
                    print("🏃‍♂️ Movement resumed after \(Int(secondsStopped)) seconds. Canceling stop checks.")
                }
            }

            lastMovementTime = Date()
            addStopNotified = false
            endTripNotified = false
        } else {
            if let last = lastMovementTime {
                let secondsStopped = Date().timeIntervalSince(last)

                if secondsStopped < 2 {
                    print("🕒 Starting inactivity timer...")
                } else {
                    print("⏱️ Inactivity duration: \(Int(secondsStopped))s")
                }

                if secondsStopped > 90 && !addStopNotified {
                    sendAddStopNotification()
                    addStopNotified = true
                    print("🔔 Sent: Add Stop Reminder")
                }

                if secondsStopped > 420 && !endTripNotified {
                    sendStopReminderNotification()
                    endTripNotified = true
                    print("🔔 Sent: End Trip Reminder")
                }
            } else {
                lastMovementTime = Date()
                print("🕒 Inactivity timer started for the first time.")
            }
        }
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        print("🔄 Location auth changed: \(CLLocationManager.authorizationStatus().rawValue)")
        if CLLocationManager.authorizationStatus() == .authorizedAlways {
            startMonitoring()
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("❌ Location manager failed: \(error)")
    }
}
