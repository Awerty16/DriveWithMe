//
//  Home.swift
//  WatchOS Drive With Me! Watch App
//
//  Created by Aiden Mathew on 8/9/25.
//

import SwiftUI
import MapKit
struct SpeedometerGaugeStyle: GaugeStyle {
    @EnvironmentObject var userDefaultsManager: WatchUserDefaultsManager
    var frameHeight: Int
    var frameWidth: Int
   
    init(frameHeight: Int, frameWidth: Int) {

        self.frameHeight = frameHeight
        self.frameWidth = frameWidth
        
    }
    private var purpleGradient = LinearGradient(gradient: Gradient(colors: [ Color(red: 207/255, green: 150/255, blue: 207/255), Color(red: 107/255, green: 116/255, blue: 179/255) ]), startPoint: .trailing, endPoint: .leading)

    func makeBody(configuration: Configuration) -> some View {
        ZStack {

            Circle()
                .foregroundColor(Color.gray.opacity(0.15))

            Circle()
                .trim(from: 0, to: 0.75 * configuration.value)
                .stroke(purpleGradient, lineWidth: 20)
                .rotationEffect(.degrees(135))

            Circle()
                .trim(from: 0, to: 0.75)
                .stroke(Color.black, style: StrokeStyle(lineWidth: 10, lineCap: .butt, lineJoin: .round, dash: [1, 34], dashPhase: 0.0))
                .rotationEffect(.degrees(135))

            VStack {
                configuration.currentValueLabel
                    .font(.system(size: 80, weight: .bold, design: .rounded))
                    .foregroundColor(.gray)
                
               
                Text("Hours")
                    .font(.system(.body, design: .rounded))
                    .bold()
                    .foregroundColor(.gray)
              
                Text("\(userDefaultsManager.minutesRecorded%60) Minutes")
                    .font(.system(.body, design: .rounded))
                    .bold()
                    .foregroundColor(.gray)
                    
            }

        }
        .frame(width:CGFloat(frameWidth),height: CGFloat(frameHeight))

    }

}

struct Home: View {
    @EnvironmentObject var userDefaultsManager: WatchUserDefaultsManager
    @State var progress = 0.0
    @State var currentHours = 0.0
    @State var showList = false
    @State var showLogDrive = false
    @State var showRecordingView = false
    @EnvironmentObject var tripManager: TripDataManager
    @State private var mapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 34.0522, longitude: -118.2437),
        span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
    )
    var latestTrip: Trip? {
        tripManager.savedTrips.sorted { $0.date > $1.date }.first
    }
    var body: some View {
        NavigationStack {
            ScrollView{
                
                Gauge(value: progress, in: 0...Double(userDefaultsManager.drivingGoal)) {
                    Image(systemName: "gauge.medium")
                        .font(.system(size: 50.0))
                } currentValueLabel: {
                    Text("\(currentHours.formatted(.number))")
                    
                }
                .gaugeStyle(SpeedometerGaugeStyle(frameHeight: 170, frameWidth: 160))
                Text("Latest Drive")
                    .font(.title)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.leading)
              
                if let trip = latestTrip, trip.stops.count >= 2 {
                    let start = trip.stops.first!
                    let end = trip.stops.last!
                    Map(coordinateRegion: $mapRegion, annotationItems: [start, end]) { stop in
                        MapMarker(
                            coordinate: CLLocationCoordinate2D(latitude: stop.latitude, longitude: stop.longitude),
                            tint: stop == start ? .green : .red
                        )
                    }
                    .onAppear {
                        let centerLat = (start.latitude + end.latitude) / 2
                        let centerLon = (start.longitude + end.longitude) / 2
                        mapRegion = MKCoordinateRegion(
                            center: CLLocationCoordinate2D(latitude: centerLat, longitude: centerLon),
                            span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
                        )
                    }
                    .frame(width:190,height: 100)
                    .cornerRadius(10)
                } else {
                   Spacer()
                }
                VStack{
                    if let trip = latestTrip {
                        HStack {
                            Spacer()
                            Image(systemName: "clock")
                                .fontWeight(.heavy)
                                .foregroundStyle(.orange)
                            Text("Time \(trip.minutes / 60)h \(trip.minutes % 60)m")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundStyle(.orange)
                            Spacer()
                            Image(systemName: "location.fill")
                                .fontWeight(.heavy)
                                .foregroundStyle(.blue)
                            Text("Distance \(trip.totalDistance)")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundStyle(.blue)
                            Spacer()
                        }
                    } else {
                        Text("No recent trips.")
                            .foregroundStyle(.secondary)
                    }
                 
                }

                .padding()
                Button{
                    showList = true
                }label: {
                    HStack{
                        Image(systemName: "list.bullet")
                        Text("View All")
                    }
                }
                .buttonStyle(.glass)
                Text("Looking for settings? Edit the app setting in the iPhone app.")
                    .padding(.horizontal,20)
                    .multilineTextAlignment(.center)
                    .font(.caption)
                    .foregroundStyle(.gray)
                    .onAppear{
                    currentHours = Double(userDefaultsManager.minutesRecorded/60)
                        print("Current Hours:\(currentHours)")
                        progress = Double(userDefaultsManager.minutesRecorded)/60
                        print("current hours:\(currentHours)")
                              print("progress:\(progress)")
                        print("drivng goal:\(userDefaultsManager.drivingGoal)")

                                    
                    }
                    .onChange(of: userDefaultsManager.minutesRecorded){
                        currentHours = Double(userDefaultsManager.minutesRecorded/60)
                        progress = Double(userDefaultsManager.minutesRecorded)/60
                    }
                    .navigationDestination(isPresented: $showList) {
                                    DrivesListView()
                            .environmentObject(tripManager)
                                }
                    .navigationDestination(isPresented: $showLogDrive) {
                                  LogDrive()
                            .environmentObject(tripManager)
                            .environmentObject(userDefaultsManager)
                                }
                    .navigationDestination(isPresented: $showRecordingView) {
                        if userDefaultsManager.isRecording{
                            RecordingView(distance: $userDefaultsManager.Distance, startDate: $userDefaultsManager.driveStartDate)
                                .environmentObject(userDefaultsManager)
                        }else{
                            NavigationStack{
                                SessionEnded()
                            }
                        }
                    }
                
                .toolbar{
                    ToolbarItem(placement:.topBarLeading){
                        Button{
                            showRecordingView = true
                        }label:{
                            if userDefaultsManager.isRecording{
                            Image(systemName: "play")
                                .padding(5)
                                .background(.blue)
                                .clipShape(Circle())
                            }else{
                                Image(systemName: "play")
                            }
                        }
                    }
                    ToolbarItem(placement:.topBarTrailing){
                        Button{
                            showLogDrive = true
                        }label:{
                            Image(systemName: "plus")
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack{
        let wUDF = WatchUserDefaultsManager()
        Home()
            .environmentObject(wUDF)
            .environmentObject(TripDataManager(userDefaultsManager: wUDF))
    }
}
