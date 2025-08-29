//
//  WatchWidgets.swift
//  WatchWidgets
//
//  Created by Aiden Mathew on 8/19/25.
//

import WidgetKit
import SwiftUI

// MARK: - Provider

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        completion(SimpleEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> ()) {
        let currentDate = Date()
        let entries = (0..<5).map { offset in
            SimpleEntry(date: Calendar.current.date(byAdding: .minute, value: offset * 15, to: currentDate)!)
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    // you can later add fields like minutesRecorded etc.
}

// MARK: - Play Button Widget

struct PlayButtonWidgetEntryView: View {
    var entry: SimpleEntry
    
    var body: some View {
        Image(systemName: "play")
            .foregroundStyle(.white)
        .widgetURL(URL(string: "drivewithme://startDrive"))
    }
}

struct PlayButtonWidget: Widget {
    let kind: String = "PlayButtonWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            PlayButtonWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Play Button")
        .description("A simple play button widget.")
        .supportedFamilies([.accessoryCircular])
    }
}

// MARK: - Car Widget

struct CarWidgetEntryView: View {
    var entry: SimpleEntry
    
    var body: some View {
        Image(systemName: "car.fill")
            .symbolRenderingMode(.palette)
            .foregroundStyle(.indigo)
    }
}

struct CarWidget: Widget {
    let kind: String = "CarWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            CarWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Car Widget")
        .description("A small widget with a car icon.")
        .supportedFamilies([.accessoryCircular])
    }
}




// MARK: - Speedometer Widget

struct SpeedometerEntry: TimelineEntry {
    let date: Date
    let minutesRecorded: Int
    let drivingGoal: Int
}

struct SpeedometerProvider: TimelineProvider {
    func placeholder(in context: Context) -> SpeedometerEntry {
        SpeedometerEntry(date: Date(), minutesRecorded: 0, drivingGoal: 600)
    }

    func getSnapshot(in context: Context, completion: @escaping (SpeedometerEntry) -> ()) {
        let defaults = UserDefaults(suiteName: "group.aiden.DriveWithMe")
        let minutes = defaults?.integer(forKey: "minutesRecorded") ?? 0
        let goal = defaults?.integer(forKey: "drivingGoal") ?? 600 // fallback 10h
        completion(SpeedometerEntry(date: Date(), minutesRecorded: minutes, drivingGoal: goal))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SpeedometerEntry>) -> ()) {
        let defaults = UserDefaults(suiteName: "group.aiden.DriveWithMe")
        let minutes = defaults?.integer(forKey: "minutesRecorded") ?? 0
        let goal = defaults?.integer(forKey: "drivingGoal") ?? 600

        let entry = SpeedometerEntry(date: Date(), minutesRecorded: minutes, drivingGoal: goal)
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 1, to: Date())! // refresh every min
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}


struct SpeedometerWidgetEntryView: View {
    var entry: SpeedometerEntry

    var body: some View {
        let currentHours = Double(entry.minutesRecorded/60)
       let progress = Double(entry.minutesRecorded)/60

        Gauge(value: progress, in: 0...Double(entry.drivingGoal)) { // you can change max scale
            
        } currentValueLabel: {
            Text("\(currentHours.formatted(.number))")
                .fontWeight(.bold)
                .foregroundColor(.white)
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .tint(LinearGradient(gradient: Gradient(colors: [ Color(red: 207/255, green: 150/255, blue: 207/255), Color(red: 107/255, green: 116/255, blue: 179/255) ]), startPoint: .trailing, endPoint: .leading))
        .widgetURL(URL(string: "drivewithme://openSpeedometer")) // tapping widget opens app
        .containerBackground(for: .widget) {
            Color.clear
        }
    }
}

struct SpeedometerWidget: Widget {
    let kind: String = "SpeedometerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SpeedometerProvider()) { entry in
            SpeedometerWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Mini Speedometer")
        .description("A small speedometer-style widget showing hours driven.")
        .supportedFamilies([.accessoryCircular])
    }
}

struct WatchWidgets_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            PlayButtonWidgetEntryView(entry: SimpleEntry(date: Date()))
                .containerBackground(for: .widget) {
                    Color.clear
                }
                .previewContext(WidgetPreviewContext(family: .accessoryCircular))
                .containerBackground(for: .widget) {
                    Color.clear
                }
            
            CarWidgetEntryView(entry: SimpleEntry(date: Date()))
                .previewContext(WidgetPreviewContext(family: .accessoryCircular))
                .containerBackground(for: .widget) {
                    Color.clear
                }
            
            SpeedometerWidgetEntryView(
                      entry: SpeedometerEntry(date: Date(), minutesRecorded: 120, drivingGoal: 40) // 2 hours
                  )
                .previewContext(WidgetPreviewContext(family: .accessoryCircular))
                .containerBackground(for: .widget) {
                    Color.clear
                }
        }
    }
}
