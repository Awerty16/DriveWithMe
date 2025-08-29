//
//  NotificationManager.swift
//  Drive With Me!
//
//  Created by Aiden Mathew on 8/4/25.
//


import Foundation
import UserNotifications
import Combine

@MainActor
class NotificationManager: NSObject, UNUserNotificationCenterDelegate, ObservableObject {
    private var driveSessionManager: DriveSessionManager?
    let objectWillChange = ObservableObjectPublisher()
    init(driveSessionManager: DriveSessionManager) {
        self.driveSessionManager = driveSessionManager
        super.init()
        UNUserNotificationCenter.current().delegate = self
        registerNotificationCategories()
    }

    

    // MARK: - Register Custom Actions

    private func registerNotificationCategories() {
        let startAction = UNNotificationAction(
            identifier: "START_RECORDING",
            title: "Start Recording",
            options: [.foreground]
        )

        let stopAction = UNNotificationAction(
            identifier: "STOP_RECORDING",
            title: "Stop Recording",
            options: [.destructive]
        )

        let addStopAction = UNNotificationAction(
            identifier: "ADD_STOP",
            title: "Add Stop",
            options: [.foreground]
        )

        let dismissAction = UNNotificationAction(
            identifier: "DISMISS",
            title: "Dismiss",
            options: [.destructive]
        )

        let drivingCategory = UNNotificationCategory(
            identifier: "DRIVING_REMINDER",
            actions: [startAction, dismissAction],
            intentIdentifiers: [],
            options: []
        )

        let stoppedCategory = UNNotificationCategory(
            identifier: "STOP_REMINDER",
            actions: [addStopAction, stopAction],
            intentIdentifiers: [],
            options: []
        )

        UNUserNotificationCenter.current().setNotificationCategories([drivingCategory, stoppedCategory])
    }

    // MARK: - Trigger Notifications

    func sendDrivingReminderNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Are you driving?"
        content.body = "We noticed you're in your car. Start recording your trip?"
        content.sound = .default
        content.categoryIdentifier = "DRIVING_REMINDER"

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)

        let request = UNNotificationRequest(
            identifier: "driving_reminder",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to schedule driving notification: \(error)")
            }
        }
    }

    func sendStopReminderNotification() {
        let content = UNMutableNotificationContent()
        content.title = "You haven't moved in a while"
        content.body = "Do you want to add a stop or end your trip?"
        content.sound = .default
        content.categoryIdentifier = "STOP_REMINDER"

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)

        let request = UNNotificationRequest(
            identifier: "stop_reminder",
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Failed to schedule stop notification: \(error)")
            }
        }
    }

    // MARK: - Handle Notification Taps

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        print("🔔 Notification action received: \(response.actionIdentifier)")

        switch response.actionIdentifier {
        case "START_RECORDING":
            print("🔄 User tapped Start Recording")
            driveSessionManager?.start()

        case "STOP_RECORDING":
            print("🛑 User tapped Stop Recording")
            driveSessionManager?.stop()

        case "ADD_STOP":
            print("📍 User tapped Add Stop")
            driveSessionManager?.addStop()

        case UNNotificationDefaultActionIdentifier:
            print("📬 User tapped the notification body (default action)")

            let category = response.notification.request.content.categoryIdentifier

            switch category {
            case "DRIVING_REMINDER":
                print("🟢 Default tap on DRIVING_REMINDER → Start Recording")
                driveSessionManager?.start()

            case "STOP_REMINDER":
                print("🟠 Default tap on STOP_REMINDER → Add Stop")
                driveSessionManager?.addStop()

            default:
                print("🔵 Default tap on unknown category → Just opening app")
            }

        case "DISMISS":
            print("❎ User dismissed the notification")

        default:
            print("❓ Unknown notification action")
        }

        completionHandler()
    }

    // Optional: show notification while app is in foreground
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}
