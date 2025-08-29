//  DriveWithMeLiveActivitiesLiveActivity.swift
//  DriveWithMeLiveActivities
//
//  Created by Aiden Mathew on 8/5/25.

import ActivityKit
import WidgetKit
import SwiftUI

struct LiveStop: Codable, Hashable {
    var position: Int
    var iconName: String
}

struct DriveWithMeLiveActivitiesAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var totalMinutes: Int
        var distance: String
        var stops: [LiveStop]
    }
    var startTime: Date
    var name: String
}

struct DriveWithMeLiveActivitiesLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DriveWithMeLiveActivitiesAttributes.self) { context in
            LiveActivityContent(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    LiveActivityContent.CenterRegion(context: context)
                }
                // Reverted BottomRegion visuals to original capsule style
                DynamicIslandExpandedRegion(.bottom) {
                    LiveActivityContent.BottomRegion(context: context)
                }
            } compactLeading: {
                LiveActivityContent.CompactLeading(context: context)
            } compactTrailing: {
                LiveActivityContent.CompactTrailing(context: context)
            } minimal: {
                LiveActivityContent.Minimal()
            }
            .widgetURL(URL(string: "app://trip"))
            .keylineTint(Color.blue)
        }
        .supplementalActivityFamilies([.small])
    }
}

// Dynamic max range: base 120 for first 60 minutes, then +3 per minute after 60.
private func dynamicMaxMinutes(for elapsedMinutes: Int) -> Int {
    if elapsedMinutes <= 60 {
        return 120
    } else {
        return 120 + (elapsedMinutes - 60) * 3
    }
}

struct LiveActivityContent: View {
    var context: ActivityViewContext<DriveWithMeLiveActivitiesAttributes>
    @Environment(\.activityFamily) var activityFamily
    
    var body: some View {
        switch activityFamily {
        case .small:
            // Provide a compact layout for the .small family
            ZStack {
                LinearGradient(colors: [.black, .indigo],
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing)
                VStack{
                    HStack{
                        StatCardSmall(title: "Time", icon: "clock", color: .white, timer: true,date: context.attributes.startTime)
                        StatCardSmall(title: "Distance", value: context.state.distance, icon: "road.lanes", color: .white, timer: false)
                    }
                    HStack(spacing: 8){
                        Image(systemName: "car")
                            .foregroundColor(.black)
                            .padding(2)
                            .background(
                                LinearGradient(colors: [.indigo, .blue],
                                               startPoint: .topLeading,
                                               endPoint: .bottomTrailing)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        // Compact progress bar with stops in small family
                        SmallProgressBar(context: context)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 6)
            }
            .activityBackgroundTint(.black)
            .activitySystemActionForegroundColor(.white)
        default:
            // Lock screen / banner
            ZStack {
                LinearGradient(colors: [.black, .indigo],
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing)
                VStack(spacing: 7) {
                    // Header
                    HStack {
                        HStack(spacing: 8) {
                            Image(systemName: "car")
                                .foregroundColor(.black)
                                .padding(8)
                                .background(
                                    LinearGradient(colors: [.indigo, .blue],
                                                   startPoint: .topLeading,
                                                   endPoint: .bottomTrailing)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            VStack(alignment: .leading) {
                                Text("Drive with me!")
                                    .font(.headline)
                                    .foregroundColor(.white)
                            }
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(context.state.stops.count)")
                                .font(.system(size: 34, weight: .bold))
                                .foregroundColor(.white)
                            Text("Stops")
                                .font(.caption2)
                                .foregroundColor(.gray.opacity(0.8))
                        }
                    }
                    // Stats
                    HStack(alignment: .firstTextBaseline, spacing: 24) {
                        StatCard(title: "Time", icon: "clock", color: .white, timer: true, date: context.attributes.startTime)
                        Spacer()
                        StatCard(title: "Miles", value: context.state.distance, icon: "road.lanes", color: .white, timer: false)
                    }
                    // Progress + markers
                    GeometryReader { geo in
                        let elapsed = context.state.totalMinutes
                        let maxMinutes = dynamicMaxMinutes(for: elapsed)
                        let percent = max(0.0, min(1.0, Double(elapsed) / Double(maxMinutes)))
                        let barWidth = geo.size.width * percent
                        
                        ZStack(alignment: .leading) {
                            // Background track
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.black.opacity(0.25))
                                .frame(height: 10)
                            
                            // Foreground gradient bar (indigo + purple)
                            RoundedRectangle(cornerRadius: 6)
                                .fill(LinearGradient(colors: [.indigo, .purple],
                                                     startPoint: .leading,
                                                     endPoint: .trailing))
                                .frame(width: barWidth, height: 10)
                            
                            // Stop markers: smaller (16x16), centered vertically on 10pt bar
                            ForEach(context.state.stops, id: \.self) { stop in
                                let markerSize: CGFloat = 16
                                ZStack {
                                    Circle()
                                        .fill(Color.white)
                                        .frame(width: markerSize, height: markerSize)
                                        .overlay(
                                            Circle()
                                                .stroke(Color.indigo, lineWidth: 1.5)
                                        )
                                    Image(systemName: stop.iconName)
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundColor(.indigo)
                                }
                                .offset(
                                    x: geo.size.width * CGFloat(stop.position) / CGFloat(maxMinutes) - markerSize / 2,
                                    y: 0
                                )
                            }
                        }
                    }
                    .frame(height: 24)
                    // Removed the "X Stops" footer line here
                }
                .padding()
            }
            .activityBackgroundTint(.black)
            .activitySystemActionForegroundColor(.white)
        }
    }
}

extension LiveActivityContent {
    struct CenterRegion: View {
        var context: ActivityViewContext<DriveWithMeLiveActivitiesAttributes>
        var body: some View {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.attributes.startTime, style: .timer)
                        .font(.system(size: 24, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                    Text("Time")
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text(context.state.distance)
                        .font(.system(size: 24, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                    Text("Miles")
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
            }
            .padding(.horizontal)
        }
    }
    
    struct BottomRegion: View {
        var context: ActivityViewContext<DriveWithMeLiveActivitiesAttributes>
        var body: some View {
            // Original capsule style and offsets/colors for Dynamic Island bottom region
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 4)
                    Capsule()
                        .fill(Color.blue)
                        .frame(width: geo.size.width * CGFloat(context.state.totalMinutes) / 120.0, height: 4)
                    ForEach(context.state.stops, id: \.self) { stop in
                        ZStack {
                            Circle()
                                .fill(Color.white)
                                .frame(width: 30, height: 30)
                                .overlay(
                                    Circle()
                                        .stroke(Color.green, lineWidth: 2)
                                )
                            Image(systemName: stop.iconName)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.green)
                        }
                        .offset(
                            x: geo.size.width * CGFloat(stop.position) / 120.0 - 12,
                            y: 0
                        )
                    }
                }
            }
            .frame(height: 8)
            .padding(.horizontal)
        }
    }
    
    struct CompactLeading: View {
        var context: ActivityViewContext<DriveWithMeLiveActivitiesAttributes>
        var body: some View {
            Text(context.attributes.startTime, style: .timer)
                .font(.system(size: 20, weight: .heavy, design: .serif))
                .foregroundColor(.white)
        }
    }
    
    struct CompactTrailing: View {
        var context: ActivityViewContext<DriveWithMeLiveActivitiesAttributes>
        var body: some View {
            Text(context.state.distance)
                .font(.system(size: 20, weight: .heavy, design: .monospaced))
                .foregroundColor(.white)
        }
    }
    
    struct Minimal: View {
        var body: some View {
            Image("AppIconImage")
                .resizable()
                .frame(width: 20, height: 20)
        }
    }
    
    // MARK: - Small Progress Bar
    struct SmallProgressBar: View {
        var context: ActivityViewContext<DriveWithMeLiveActivitiesAttributes>
        
        var body: some View {
            GeometryReader { geo in
                let elapsed = context.state.totalMinutes
                let maxMinutes = dynamicMaxMinutes(for: elapsed)
                let percent = max(0.0, min(1.0, Double(elapsed) / Double(maxMinutes)))
                let barWidth = geo.size.width * percent
                let barHeight: CGFloat = 6
                let markerSize: CGFloat = 12
                
                ZStack(alignment: .leading) {
                    // Background track
                    RoundedRectangle(cornerRadius: barHeight / 2)
                        .fill(Color.black.opacity(0.25))
                        .frame(height: barHeight)
                    
                    // Foreground gradient bar
                    RoundedRectangle(cornerRadius: barHeight / 2)
                        .fill(LinearGradient(colors: [.indigo, .purple],
                                             startPoint: .leading,
                                             endPoint: .trailing))
                        .frame(width: barWidth, height: barHeight)
                    
                    // Stop markers
                    ForEach(context.state.stops, id: \.self) { stop in
                        ZStack {
                            Circle()
                                .fill(Color.white)
                                .frame(width: markerSize, height: markerSize)
                                .overlay(
                                    Circle()
                                        .stroke(Color.indigo, lineWidth: 1.2)
                                )
                            Image(systemName: stop.iconName)
                                .font(.system(size: 7, weight: .bold))
                                .foregroundColor(.indigo)
                        }
                        .offset(
                            x: geo.size.width * CGFloat(stop.position) / CGFloat(maxMinutes) - markerSize / 2,
                            y: 0
                        )
                    }
                }
            }
            .frame(height: 12) // GeometryReader container height
            .padding(.trailing, 4)
        }
    }
}

struct StatCard: View {
    var title: String
    var value: String?
    var icon: String
    var color: Color
    var timer: Bool
    var date:Date?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.caption2)
                    .foregroundColor(.gray.opacity(0.8))
                Spacer()
                Image(systemName: icon)
                    .foregroundColor(color)
            }
            if timer {
                Text(date!,style:.timer)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.white)
            } else {
                Text(value!)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.white)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 70)
        .background(Color.black.opacity(0.3))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(0.4), lineWidth: 1)
        )
        .cornerRadius(12)
    }
}

// Smaller version of StatCard for small widget family
struct StatCardSmall: View {
    var title: String
    var value: String?
    var icon: String
    var color: Color
    var timer: Bool
    var date:Date?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.caption2)
                    .foregroundColor(.gray.opacity(0.8))
                Spacer()
                Image(systemName: icon)
                    .foregroundColor(color)
                    .font(.caption)
            }
            if timer{
                Text(date!,style:.timer)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
            }else{
                Text(value!)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
            }
        }
        .padding(6)
        .frame(maxWidth: .infinity, minHeight: 40, maxHeight: 48)
        .background(Color.black.opacity(0.3))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(0.4), lineWidth: 1)
        )
        .cornerRadius(12)
    }
}

private extension DriveWithMeLiveActivitiesLiveActivity {
    func formatElapsedTime(from startDate: Date) -> String {
        let elapsedTime = Int(Date().timeIntervalSince(startDate))
        return formatElapsedTime(from: elapsedTime)
    }
    func formatElapsedTime(from totalSeconds: Int) -> String {
        if totalSeconds < 3600 {
            let minutes = totalSeconds / 60
            let seconds = totalSeconds % 60
            return String(format: "%02d:%02d", minutes, seconds)
        } else {
            let hours = totalSeconds / 3600
            let minutes = (totalSeconds % 3600) / 60
            return String(format: "%02d:%02d", hours, minutes)
        }
    }
}

extension DriveWithMeLiveActivitiesAttributes {
    fileprivate static var preview: DriveWithMeLiveActivitiesAttributes {
        DriveWithMeLiveActivitiesAttributes(startTime: Date(), name: "Preview Trip")
    }
}

extension DriveWithMeLiveActivitiesAttributes.ContentState {
    fileprivate static var example: DriveWithMeLiveActivitiesAttributes.ContentState {
        DriveWithMeLiveActivitiesAttributes.ContentState(
            totalMinutes: 105,
            distance: "23.4 mi",
            stops: [
                .init(position: 20, iconName: "tree.fill"),
                .init(position: 21, iconName: "tree.fill"),
                .init(position: 45, iconName: "figure.run"),
                .init(position: 80, iconName: "fork.knife")
            ]
        )
    }
}

#Preview("Notification", as: .content, using: DriveWithMeLiveActivitiesAttributes.preview) {
    DriveWithMeLiveActivitiesLiveActivity()
} contentStates: {
    DriveWithMeLiveActivitiesAttributes.ContentState.example
}

