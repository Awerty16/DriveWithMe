//
//  AppFeatures.swift
//  Drive With Me!
//
//  Created by Aiden Mathew on 8/17/25.
//

import SwiftUI
import TipKit




struct AppFeaturesPreviewFrame: View {
    @State private var step = 0
    
    var body: some View {
        VStack {
            Spacer(minLength: 220) // smaller spacer at top
            
            VStack(spacing: 8) { // tighter spacing between texts & button
                if step == 0 {
                    Text("The Home Screen")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                        .animation(.easeInOut, value: step)
                    Text("This is your Home Screen - your driving journey starts here!")
                        .multilineTextAlignment(.center) 
                        .padding(.horizontal)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                        .animation(.easeInOut, value: step)
                } else if step == 1 {
                    Text("Start a Drive")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                        .animation(.easeInOut, value: step)
                    Text("Tap the play button to begin logging your drive.")
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                        .animation(.easeInOut, value: step)
                }
                Button {
                    withAnimation(.easeInOut) {
                        step += 1
                    }
                } label: {
                    Text(step == 1 ? "Done" : "Next")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(.white)
                        .frame(height: 50)
                        .background(.blue)
                        .cornerRadius(25)
                }
                .buttonStyle(.glass)
            }
            .padding(.horizontal)
            .padding(.bottom, 10) // 👈 pulls it closer to the phone
            
            Spacer()
            
            ZStack {
                Color.black.ignoresSafeArea()
                
                AppFeatures(step: step)
                    .frame(width: 390, height: 844)
                    .background(
                        RoundedRectangle(cornerRadius: 50)
                            .fill(Color(.systemGray5))
                            .shadow(radius: 10)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 50)
                            .stroke(Color.black.opacity(0.2), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 50))
                    .offset(y: 40) // phone position stays
            }
        }
    }
}
struct StartDriveTip: Tip {
    var title: Text { Text("Start a Drive") }
    var message: Text? { Text("Tap here to begin logging your drive.") }
    var image: Image? { Image(systemName: "play") }
}
struct AppFeatures: View {
    var step: Int

    @State private var showList = false
    @State private var logDrive = false
    @State private var showSettings = false
    @State private var recording = false
    private let startDriveTip = StartDriveTip()

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGray6)
                    .ignoresSafeArea()
 
                VStack {
              
                    // Toolbar Replacements
                    HStack {
                        VStack{
                            Button {
                                recording = true
                            } label: {
                                
                                Image(systemName: "play")
                                    .padding(8)
                                    .clipShape(Circle())
                            }
                            if step == 1 {
                                TipView(startDriveTip, arrowEdge: .bottom)
                            }
                        }
                        // Only show tip in step 1
                      

                        Spacer()

                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                                .font(.title3)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top,100)
                    .foregroundStyle(.white)
                    .task{
                              // Configure and load your tips at app launch.
                              do {
                                  try? Tips.resetDatastore()
                                  try Tips.configure()
                              }
                              catch {
                                  // Handle TipKit errors
                                  print("Error initializing TipKit \(error.localizedDescription)")
                              }
                          }
                    HStack{
                        Text("Home")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Spacer()
                    }
                    // Header
                    Text("Total Hours Driven")
                        .fontWeight(.heavy)
                        .padding()

                    // Placeholder Gauge
                    RoundedRectangle(cornerRadius: 125)
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 250, height: 250)
                        .overlay(
                            VStack {
                                Text("0")
                                    .font(.system(size: 80, weight: .bold, design: .rounded))
                                Text("/40")
                                    .font(.body.weight(.bold))
                                Text("Hours")
                                    .font(.body.weight(.bold))
                                Divider().padding(.horizontal)
                                Text("0 Minutes")
                                    .font(.body.weight(.bold))
                            }
                            .redacted(reason: .placeholder) // 👈 adds the skeleton effect
                        )

                    Spacer()

                    // Latest Drive Section
                    HStack {
                        Text("Latest Drive")
                            .font(.title)
                            .fontWeight(.bold)
                        Spacer()
                    }

                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 200)
                       

                    VStack {
                        HStack {
                            Spacer()
                            Label("Time 0h 0m", systemImage: "clock")
                                .foregroundColor(.orange)
                                .redacted(reason: .placeholder)
                            Spacer()
                            Label("Distance 0.0 mi", systemImage: "location.fill")
                                .foregroundColor(.blue)
                                .redacted(reason: .placeholder)
                            Spacer()
                        }
                    }
                    .padding(.vertical)

                    // View All Button
                    Button {
                        showList = true
                    } label: {
                        HStack {
                            Image(systemName: "list.bullet")
                                .font(.system(size: 30))
                                .foregroundColor(.indigo)
                            Text("View all")
                                .fontWeight(.bold)
                                .foregroundColor(.indigo)
                        }
                    }
                    .redacted(reason: .placeholder)

                    Spacer()

                    // Bottom Action (instead of toolbar bottomBar)
                    Button {
                        logDrive = true
                    } label: {
                        HStack {
                            Image(systemName: "car.top.arrowtriangle.front.left.fill")
                                .font(.system(size: 30))
                                .foregroundColor(.indigo)
                            VStack {
                                Text("Log a new drive")
                                    .fontWeight(.bold)
                                    .foregroundColor(.indigo)
                                Text("Press here to log a new drive")
                                    .foregroundColor(.gray)
                                    
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.gray.opacity(0.15))
                        .cornerRadius(50)
                        .redacted(reason: .placeholder)
                    }
                }
                .padding()
            }
            //.navigationTitle("Home")
        }
    }
}

#Preview("App Features") {
    AppFeaturesPreviewFrame()
        .preferredColorScheme(.dark)
}

#Preview("Home Placeholder View"){
    AppFeatures(step: 0)
        .preferredColorScheme(.dark)
}

