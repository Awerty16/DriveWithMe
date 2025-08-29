//
//  RecordingView.swift
//  RideBuddy
//
//  Created by Aiden Mathew on 8/2/25.
//
import SwiftUI
struct RecordingView: View {
    @EnvironmentObject var driveSessionManager: DriveSessionManager
    @State var showFinish = false
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack {
            Text(formatTime(driveSessionManager.elapsedTime))
                .font(.system(size: 90))
                .fontWeight(.heavy)
            Text("Time").fontWeight(.heavy)
            Divider()
            Text(String(format: "%.2f mi", driveSessionManager.distanceTraveled / 1609.34))
                .font(.system(size: 100))
                .fontWeight(.heavy)
            Text("Distance").fontWeight(.heavy)
            Divider()
            Text("Stops").fontWeight(.heavy)
            List {
                ForEach(Array(driveSessionManager.stops.enumerated()), id: \.element.id) { index, stop in
                    HStack{
                        ZStack{
                        
                           
                            Image(systemName:stop.symbol)
                                .font(.system(size: 30))
                                .background(stop.color)
                                .clipShape(.circle)
                            
                        }
                        if let name = stop.name {
                            VStack{
                                HStack{
                                    Text(name)
                                        .fontWeight(.bold)
                                    Spacer()
                                }
                                if let address = stop.address{
                                    HStack{
                                        Text(address)
                                            .font(.caption)
                                            .foregroundStyle(.gray)
                                        Spacer()
                                    }
                                }
                            }
                               
                        } else {
                            HStack{
                                ProgressView()
                                Text("Resolving address…")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                }
            }        }
        .toolbar {
            ToolbarItem(placement: .bottomBar) {
                HStack(spacing: 30) {
                    Button(action: {
                        driveSessionManager.addStop()
                    }) {
                        Image(systemName: "plus")
                        Text("Add Stop")
                    }

                    Button {
                        withAnimation(.easeIn(duration: 0.3)) {
                            showFinish.toggle()
                            if showFinish {
                                driveSessionManager.pause()
                                driveSessionManager.isFinished = true
                                driveSessionManager.isFinished = false
                            } else {
                                driveSessionManager.resume()
                            }
                        }
                    } label: {
                        HStack {
                            Image(systemName: showFinish ? "play" : "pause")
                            Text(showFinish ? "Resume" : "Pause")
                        }
                    }

                    if showFinish {
                        Button {
                            driveSessionManager.addStop()
                            dismiss()
                            driveSessionManager.isFinished = true
                        } label: {
                            HStack {
                                Image(systemName: "flag.checkered")
                                Text("Finish")
                            }
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .animation(.easeIn(duration: 0.3), value: showFinish)
            }

            ToolbarItem(placement: .topBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.down")
                }
            }
        }
    }

    func formatTime(_ time: TimeInterval) -> String {
        let hours = Int(time) / 3600
        let minutes = Int(time) / 60 % 60
        let seconds = Int(time) % 60
        return String(format: "%01d:%02d:%02d", hours, minutes, seconds)
    }
}
#Preview {
    NavigationStack{
        RecordingView()
            .environmentObject(DriveSessionManager())
    }
}
