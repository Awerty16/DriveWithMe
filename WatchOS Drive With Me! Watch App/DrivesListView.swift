//
//  DrivesListView.swift
//  Drive With Me!
//
//  Created by Aiden Mathew on 8/9/25.
//


//
//  DrivesListView.swift
//  RideBuddy
//
//  Created by Aiden Mathew on 7/31/25.
//

import SwiftUI
import MapKit

// MARK: - Drives List View
// This view displays a list of all saved trips.
struct DrivesListView: View {
    // We use the ObservableObject to automatically update the view
    // whenever a trip is added or deleted.
    @EnvironmentObject var tripManager: TripDataManager

    var body: some View {
        NavigationStack {
            List {
                // Display each saved trip in a navigation link
                ForEach(tripManager.savedTrips) { trip in
                    NavigationLink(destination: DriveDetailView(trip: trip)) {
                        VStack(alignment: .leading) {
                            Text(trip.formattedDate)
                                .font(.headline)
                            Text("Distance: \(trip.totalDistance)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                }
              //  .onDelete(perform: deleteTrip) // Add swipe-to-delete functionality
            }
            .navigationTitle("Your Drives")
        
        }
    }

    // Function to handle the deletion of a trip from the list
    private func deleteTrip(at offsets: IndexSet) {
        offsets.forEach { index in
            tripManager.deleteTrip(at: index)
        }
    }
}


// MARK: - Drive Detail View
// This view shows all the details for a single trip, now with a map.
struct DriveDetailView: View {
    var trip: Trip
    
    // State for the map region, initialized based on the trip's stops
    @State private var mapRegion: MKCoordinateRegion = MKCoordinateRegion()
    
    var body: some View {
        VStack(spacing: 0) {
            // Map view to show the stops
            Map(coordinateRegion: $mapRegion, annotationItems: trip.stops) { stop in
                MapMarker(coordinate: CLLocationCoordinate2D(latitude: stop.latitude, longitude: stop.longitude), tint: stop.iconColor)
            }
            .frame(height: 100) // Set a fixed height for the map
            .cornerRadius(15)
            .onAppear {
                // Calculate the map region to fit all the stops when the view appears
                calculateMapRegion()
            }
            
            List {
                // Display trip details in a read-only list
                Section(header: Text("Route")) {
                    ForEach(trip.stops) { stop in
                        HStack {
                            Image(systemName: stop.iconName)
                                .font(.headline)
                                .foregroundColor(stop.iconColor)
                                .frame(width: 30, height: 30)
                            Text(stop.name)
                                .font(.body)
                        }
                    }
                }
                
                Section(header: Text("Trip Summary")) {
                    HStack {
                        Text("Total Distance")
                        Spacer()
                        Text(trip.totalDistance)
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Travel Time")
                        Spacer()
                        Text("\(trip.minutes / 60) hr \(trip.minutes % 60) min")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .listStyle(.automatic)
        }
        .navigationTitle(trip.formattedDate)
    }
    
    // Function to calculate the map region to fit all stops
    private func calculateMapRegion() {
        guard !trip.stops.isEmpty else { return }

        let coordinates = trip.stops.map {
            CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude)
        }

        // Handle case where all coordinates are identical
        if coordinates.count == 1 || coordinates.allSatisfy({ $0.latitude == coordinates.first!.latitude && $0.longitude == coordinates.first!.longitude }) {
            mapRegion = MKCoordinateRegion(
                center: coordinates.first!,
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            )
            return
        }

        // Calculate min/max lat/lon
        let lats = coordinates.map { $0.latitude }
        let lons = coordinates.map { $0.longitude }

        let minLat = lats.min()!
        let maxLat = lats.max()!
        let minLon = lons.min()!
        let maxLon = lons.max()!

        let centerLat = (minLat + maxLat) / 2
        let centerLon = (minLon + maxLon) / 2

        // Add padding (10–25%)
        let latSpan = (maxLat - minLat) * 1.25
        let lonSpan = (maxLon - minLon) * 1.25

        // Prevent over-zooming when points are too close
        let minSpan = 0.01
        let finalLatSpan = max(latSpan, minSpan)
        let finalLonSpan = max(lonSpan, minSpan)

        mapRegion = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: centerLat, longitude: centerLon),
            span: MKCoordinateSpan(latitudeDelta: finalLatSpan, longitudeDelta: finalLonSpan)
        )
    }
}


// MARK: - Previews
struct DrivesListView_Previews: PreviewProvider {
    // We create a mock trip manager for the preview
    static private var mockTripManager = TripDataManager(userDefaultsManager: WatchUserDefaultsManager())
    
    static var previews: some View {
        DrivesListView()
            .environmentObject(mockTripManager)
            .preferredColorScheme(.dark)
    }
}
