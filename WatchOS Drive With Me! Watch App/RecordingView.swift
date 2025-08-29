//
//  RecordingView.swift
//  WatchOS Drive With Me! Watch App
//
//  Created by Aiden Mathew on 8/10/25.
//

import SwiftUI
import Combine

struct RecordingView: View {
    @State var showControls = false
    @State private var tick = 0
    @Binding var distance: String
    @Binding var startDate: Date
    @EnvironmentObject var userDefaultsManager: WatchUserDefaultsManager
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
       
    var elapsedTime: String {
        let seconds = Int(Date().timeIntervalSince(startDate))
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60
        return String(format: "%d:%02d:%02d", hours, minutes, secs)
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack {
                    Text(elapsedTime)
                        .fontWeight(.heavy)
                        .font(.system(size: 50))
                    Text("Time")
                        .fontWeight(.bold)
                    Divider()
                    Text(distance)
                        .fontWeight(.heavy)
                        .font(.system(size: 50))
                    Text("Distance")
                        .fontWeight(.bold)
                }
                .onReceive(timer) { _ in
                    if !(userDefaultsManager.isPaused){
                        tick += 1
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showControls = true
                        } label: {
                            Image(systemName: "ellipsis")
                        }
                    }
                }
                .sheet(isPresented: $showControls) {
                    NavigationStack {
                        ControlsandStops()
                            .environmentObject(userDefaultsManager)
                    }
                }
            }
        }
    }
}

struct ControlsandStops: View {
    @EnvironmentObject var userDefaultsManager: WatchUserDefaultsManager
    @Environment(\.dismiss) var dismiss
    @State var isPaused = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                
                // Top row of controls
                HStack(spacing: 16) {
                    Button {
                        if isPaused {
                            WatchSessionManager.shared.sendInstantCommand(["pause": false])
                            isPaused = false
                        } else {
                            WatchSessionManager.shared.sendInstantCommand(["pause": true])
                            isPaused = true
                        }
                        
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: isPaused ? "play" : "pause")
                            Text(isPaused ? "Resume" : "Pause")
                                .font(.caption2)
                        }
                    }
                    .buttonStyle(.plain)

               

                    Button {
                        WatchSessionManager.shared.sendInstantCommand(["addStop": true])
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: "plus")
                            Text("Add Stop")
                                .font(.caption2)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 8)

                Divider()

                // Stops list
                Text("Stops")
                    .fontWeight(.bold)

                List {
                    ForEach(userDefaultsManager.stops) { stop in
                        HStack {
                            Image(systemName: stop.symbol)
                                .font(.system(size: 24))
                                .background(Color(stop.color))
                                .clipShape(Circle())

                            if let name = stop.name {
                                VStack(alignment: .leading) {
                                    Text(name)
                                        .fontWeight(.bold)
                                    if let address = stop.address {
                                        Text(address)
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                }
                            } else {
                                HStack {
                                    ProgressView()
                                    Text("Resolving address…")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 8)
            .toolbar {
                ToolbarItem(placement: .bottomBar) {
                    Button(role: .cancel) {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.headline)
                    }
                }
            }
        }
        .ignoresSafeArea(.all)
        .onChange(of:isPaused){
            userDefaultsManager.isPaused = isPaused
        }
    }
}



#Preview {
    NavigationStack {
        RecordingView(distance: .constant("6.28mi"), startDate: .constant(Date()))
            .environmentObject(WatchUserDefaultsManager())
    }
}
#Preview("Controls and Stops") {
    NavigationStack {
        ControlsandStops()
            .environmentObject(WatchUserDefaultsManager())
    }
}
