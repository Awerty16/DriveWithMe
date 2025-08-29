//
//  Home.swift
//  RideBuddy
//
//  Created by Aiden Mathew on 7/29/25.
//

import SwiftUI
import MapKit

struct SpeedometerGaugeStyle: GaugeStyle {
    @EnvironmentObject var userDefaultsManager: UserDefaultsManager
    private var purpleGradient = LinearGradient(gradient: Gradient(colors: [ Color(red: 207/255, green: 150/255, blue: 207/255), Color(red: 107/255, green: 116/255, blue: 179/255) ]), startPoint: .trailing, endPoint: .leading)

    func makeBody(configuration: Configuration) -> some View {
        ZStack {

            Circle()
                .foregroundColor(Color(.systemGray6))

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
                
                Text("/\(userDefaultsManager.drivingGoal)")
                    .font(.system(.body, design: .rounded))
                    .bold()
                    .foregroundColor(.gray)
                Text("Hours")
                    .font(.system(.body, design: .rounded))
                    .bold()
                    .foregroundColor(.gray)
                HStack{
                    VStack{
                        Divider()
                            .frame(width: 50)
                    }
                    Text("and")
                        .font(.system(.body, design: .rounded))
                        .bold()
                        .foregroundColor(.gray)
                    VStack{
                        Divider()
                            .frame(width: 50)
                    }
                }
                Text("\(userDefaultsManager.minutesRecorded%60) Minutes")
                    .font(.system(.body, design: .rounded))
                    .bold()
                    .foregroundColor(.gray)
                    
            }

        }
        .frame(width: 250, height: 250)

    }

}
struct Home: View {
    @State private var currentHours = 0.0
    @State private var hourGoal = 40.0
    @State var showList = false
    @State var logDrive = false
    @State var progress = 0.0
    @EnvironmentObject var tripManager: TripDataManager
    @EnvironmentObject var userDefaultsManager: UserDefaultsManager
    @EnvironmentObject var driveSessionManager: DriveSessionManager
    @State var completeLog = false
    @State var recording = false
    @State var showSettings = false
    @State private var showLocationWarning = false
    @State private var showLocationAlert = false
    // State for the map region
       @State private var mapRegion = MKCoordinateRegion(
           center: CLLocationCoordinate2D(latitude: 34.0522, longitude: -118.2437),
           span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
       )

    var latestTrip: Trip? {
        tripManager.savedTrips.sorted { $0.date > $1.date }.first
    }
    var body: some View {
        NavigationStack{
            VStack {
                Text("Total Hours Driven")
                    .fontWeight(.heavy)
                    .padding()
                Gauge(value: progress, in: 0...Double(userDefaultsManager.drivingGoal)) {
                           Image(systemName: "gauge.medium")
                               .font(.system(size: 50.0))
                       } currentValueLabel: {
                           Text("\(currentHours.formatted(.number))")

                       }
                       .gaugeStyle(SpeedometerGaugeStyle())
                Spacer()
                HStack{
                    Text("Latest Drive")
                        .font(.title)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.leading)
                  
                    Spacer()
                }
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
                    .frame(height: 200)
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
                                .fontWeight(.bold)
                                .foregroundStyle(.orange)
                            Spacer()
                            Image(systemName: "location.fill")
                                .fontWeight(.heavy)
                                .foregroundStyle(.blue)
                            Text("Distance \(trip.totalDistance)")
                                .fontWeight(.bold)
                                .foregroundStyle(.blue)
                            Spacer()
                        }
                    } else {
                        Text("No recent trips.")
                            .foregroundStyle(.secondary)
                    }
                 
                }
                //.padding(.bottom)
                Button{
                    showList = true
                }label:{
                    HStack{
                        Image(systemName: "list.bullet")
                            .font(.system(size: 30))
                            .foregroundStyle(.indigo)
                        VStack{
                            Text("View all")
                                .fontWeight(.bold)
                                .foregroundStyle(.indigo)
                        }
                        
                    }
                }
                Spacer()
            }
            .padding()
            .navigationTitle("Home")
            .navigationDestination(isPresented: $showList) {
                            DrivesListView()
                        }
            .sheet(isPresented: $logDrive){
                LogDrive()
                    .environmentObject(userDefaultsManager)
                    .environmentObject(driveSessionManager)
            }
            .sheet(isPresented: $showSettings){
                NavigationStack{
                    Settings()
                        .environmentObject(userDefaultsManager)
                        .environmentObject(tripManager)
                }
            }
            .onAppear{
                currentHours = Double(userDefaultsManager.minutesRecorded/60)
                print("Current Hours:\(currentHours)")
                progress = Double(userDefaultsManager.minutesRecorded)/60
                if let trip = latestTrip {
                    tripManager.generateMapSnapshot(for: trip) { image in
                        guard let img = image else { return }
                        userDefaultsManager.latestDriveSnapshotData = img.pngData()
                    }
                }
            }
            .onChange(of: userDefaultsManager.minutesRecorded){
                currentHours = Double(userDefaultsManager.minutesRecorded/60)
                progress = Double(userDefaultsManager.minutesRecorded)/60
            }
            .fullScreenCover(isPresented: $recording) {
                NavigationStack{
                    RecordingView()
                        .environmentObject(driveSessionManager)
                        .background(.black)
                }
            }
            .navigationDestination(isPresented: $completeLog) {
                let distanceMiles = driveSessionManager.distanceTraveled / 1609.34
                let totalDistanceString = String(format: "%.2f miles", distanceMiles)
                let hours = Int(driveSessionManager.elapsedTime) / 3600
                let minutes = (Int(driveSessionManager.elapsedTime) / 60) % 60

                let locationItems = convertStopsToLocationItems(driveSessionManager.stops)

                LogDrive(
                    locationItems: locationItems,
                    estimatedHours: hours,
                    estimatedMinutes: minutes,
                    totalDistance: totalDistanceString
                )
                .environmentObject(userDefaultsManager)
                .environmentObject(driveSessionManager)
            }
            .onChange(of: driveSessionManager.isFinished){
                if driveSessionManager.isFinished{
                     completeLog = true
                }
            }
            .alert("Location Access Required", isPresented: $showLocationAlert) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("Use Without Location") {
                    showLocationWarning = true
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This app needs location access to track your distance.")
            }
            .alert("Continue Without Location?", isPresented: $showLocationWarning) {
                Button("Yes, Start Recording") {
                    // Start timer-based session without location tracking
                    driveSessionManager.elapsedTime = 0
                    driveSessionManager.start() // Will not track distance if location is denied
                    recording = true
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("Distance will not be tracked unless you enable location access.")
            }

            .toolbar{
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        if driveSessionManager.isLocationAuthorized {
                            driveSessionManager.start()
                            recording = true
                        } else {
                            showLocationAlert = true
                        }
                    } label: {
                        if driveSessionManager.sessionRunning{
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
                        showSettings = true
                    }label:{
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItem(placement:.bottomBar){
                    Button{
                        logDrive = true
                    }label:{
                        HStack{
                            Image(systemName:"car.top.arrowtriangle.front.left.fill")
                                .font(.system(size:30))
                                .foregroundStyle(.indigo)
                            VStack{
                                Text("Log a new drive")
                                    .fontWeight(.bold)
                                    .foregroundStyle(.indigo)
                                Text("Press here to log a new drive")
                                    .foregroundStyle(.gray)
                            }
                        }
                        .padding()
                    }
                }
               
            }
           
        }
    }


   
    func convertStopsToLocationItems(_ stops: [Stop]) -> [LocationItem] {
        stops.map { stop in
            LocationItem(
                id: UUID(), name: stop.name ?? "Unknown",
                iconName: stop.symbol,
                iconColor: stop.color,
                latitude: stop.location.coordinate.latitude,
                longitude: stop.location.coordinate.longitude
            )
        }
    }
        
}

#Preview {
    let udf = UserDefaultsManager()
    Home()
        .environmentObject(TripDataManager(userDefaultsManager: udf))
        .environmentObject(DriveSessionManager())
        .environmentObject(udf)
        .preferredColorScheme(.dark)
}

