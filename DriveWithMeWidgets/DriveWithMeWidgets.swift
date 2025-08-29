//
//  DriveWithMeWidgets.swift
//  DriveWithMeWidgets
//
//  Created by Aiden Mathew on 8/6/25.
//

import WidgetKit
import SwiftUI
import MapKit

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        let sampleImage = UIImage(named: "SampleSnapshot")
        return SimpleEntry(
            date: Date(),
            minutesRecorded: 0,
            drivingGoal: 40,
            dailyMinutes: [("M", 40)],
            driveSnapshot: sampleImage
        )
    }

    func snapshot(for configuration: ConfigurationAppIntent, in context: Context) async -> SimpleEntry {
        let defaults = UserDefaults(suiteName: "group.aiden.DriveWithMe")!
        let minutes = defaults.integer(forKey: "minutesRecorded")
        let goal = defaults.integer(forKey: "drivingGoal")
        
        let lastFourDays: [(String, Int)] = [
            ("M", 30),
            ("T", 45),
            ("W", 20),
            ("T", 50)
        ]
        let snapshotData = defaults.data(forKey: "latestDriveSnapshotData")
        let snapshotImage = snapshotData.flatMap { UIImage(data: $0) }
      return SimpleEntry(date: Date(), minutesRecorded: minutes, drivingGoal: goal, dailyMinutes: lastFourDays,    driveSnapshot: snapshotImage)
        
    }

    func timeline(for configuration: ConfigurationAppIntent, in context: Context) async -> Timeline<SimpleEntry> {
        let defaults = UserDefaults(suiteName: "group.aiden.DriveWithMe")!
        let minutes = defaults.integer(forKey: "minutesRecorded")
        let goal = defaults.integer(forKey: "drivingGoal")
        let lastFourDays: [(String, Int)] = [
            ("M", 30),
            ("T", 45),
            ("W", 20),
            ("T", 50)
        ]
        let snapshotData = defaults.data(forKey: "latestDriveSnapshotData")
        let snapshotImage = snapshotData.flatMap { UIImage(data: $0) }
        let entry = SimpleEntry(date: Date(), minutesRecorded: minutes, drivingGoal: goal, dailyMinutes: lastFourDays,   driveSnapshot: snapshotImage)
        
        // Update every 15 minutes or as needed
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date())!
        return Timeline(entries: [entry], policy: .after(nextUpdate))
    }
}
struct SimpleEntry: TimelineEntry {
    let date: Date
    let minutesRecorded: Int
    let drivingGoal: Int
    let dailyMinutes: [(String, Int)]
    let driveSnapshot: UIImage?
}
struct DriveWithMeWidgetsEntryView: View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) var widgetFamily
    @State private var currentHours = 0.0
    @State var progress = 0.0

    var body: some View {
        switch widgetFamily {
        case .systemSmall:
            smallWidgetView
        case .systemMedium:
            mediumWidgetView
        case .systemLarge:
            largeWidgetView
        default:
            smallWidgetView
        }
    }

    var smallWidgetView: some View {
       
            VStack {
                Gauge(value: progress, in: 0...Double(entry.drivingGoal)) {
                           Image(systemName: "gauge.medium")
                               .font(.system(size: 50.0))
                       } currentValueLabel: {
                           Text("\(currentHours.formatted(.number))")
                               .font(.system(size: 40, weight: .bold, design: .rounded))

                       }
                       .gaugeStyle(SpeedometerGaugeStyle(entry: entry, frameHeight: 150, frameWidth: 150))
            }
            .padding()
            .onAppear{
                currentHours = Double(entry.minutesRecorded/60)
                print("Current Hours:\(currentHours)")
                progress = Double(entry.minutesRecorded)/60
            }
        }
    

    var mediumWidgetView: some View {
        HStack(spacing: 12){
            smallWidgetView
          
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(entry.dailyMinutes, id: \.0) { (label, minutes) in
                    VStack(spacing: 2) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.accentColor)
                            .frame(width: 10, height: scaledHeight(for: minutes))
                        Text(label)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
    }

    var largeWidgetView: some View {
        VStack {

            Gauge(value: Double(entry.minutesRecorded) / 60, in: 0...Double(entry.drivingGoal)) {
                EmptyView()
            } currentValueLabel: {
                Text("\(Double(entry.minutesRecorded / 60), format: .number)")
                    .font(.system(size: 170, weight: .bold, design: .rounded))
            }
            .gaugeStyle(SpeedometerGaugeStyle(entry: entry, frameHeight: 300, frameWidth: 300))
           
        
        
            //.padding(.horizontal)
        }
        .padding()
    }
    func scaledHeight(for minutes: Int, maxHeight: CGFloat = 40) -> CGFloat {
        let maxMinutes = 60
        return CGFloat(minutes) / CGFloat(maxMinutes) * maxHeight
    }
}



extension ConfigurationAppIntent {
    fileprivate static var smiley: ConfigurationAppIntent {
        let intent = ConfigurationAppIntent()
        intent.favoriteEmoji = "😀"
        return intent
    }
    
    fileprivate static var starEyes: ConfigurationAppIntent {
        let intent = ConfigurationAppIntent()
        intent.favoriteEmoji = "🤩"
        return intent
    }
}
struct DriveWithMeWidgets: Widget {
    let kind: String = "DriveWithMeWidgets"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: ConfigurationAppIntent.self, provider: Provider()) { entry in
            DriveWithMeWidgetsEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
    }
}
#Preview(as: .systemLarge) {
    DriveWithMeWidgets()
} timeline: {
    let sampleImage = UIImage(named: "SampleSnapshot")
    SimpleEntry(date: .now, minutesRecorded: 1260, drivingGoal: 40, dailyMinutes: [("M", 40)], driveSnapshot: sampleImage)
    
}

