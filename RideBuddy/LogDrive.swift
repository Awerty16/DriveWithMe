//
//  LogDrive.swift
//  RideBuddy
//
//  Created by Aiden Mathew on 7/31/25.
//

import SwiftUI
import MapKit

// MARK: - Extension to make SwiftUI's Color Codable
// This allows us to encode and decode the Color property in LocationItem.
extension Color: Codable {
    // A nested struct to hold the color components for encoding/decoding
    private struct CodableColor: Codable {
        let red: Double
        let green: Double
        let blue: Double
        let opacity: Double
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let codableColor = try container.decode(CodableColor.self)
        self.init(
            .sRGB,
            red: codableColor.red,
            green: codableColor.green,
            blue: codableColor.blue,
            opacity: codableColor.opacity
        )
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        let uiColor = UIColor(self)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var opacity: CGFloat = 0
        
        uiColor.getRed(&red, green: &green, blue: &blue, alpha: &opacity)
        
        let codableColor = CodableColor(red: Double(red), green: Double(green), blue: Double(blue), opacity: Double(opacity))
        try container.encode(codableColor)
    }
}


// LocationItem struct now includes latitude and longitude
struct LocationItem: Identifiable, Hashable, Codable {
    var id: UUID
    var name: String
    var iconName: String
    var iconColor: Color
    // Added latitude and longitude to store the coordinates
    var latitude: Double
    var longitude: Double

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: LocationItem, rhs: LocationItem) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Extension to map Point of Interest categories to SF Symbols
extension MKPointOfInterestCategory {
    var icon: String {
        switch self {
        case .restaurant: return "fork.knife"
        case .cafe: return "cup.and.saucer"
        case .park: return "tree.fill"
        case .hotel: return "bed.double.fill"
        case .airport: return "airplane.departure"
        case .publicTransport: return "bus.fill"
        case .gasStation: return "fuelpump.fill"
        case .carRental: return "car.fill"
        case .bakery: return "birthday.cake.fill"
        case .hospital: return "cross.fill"
        case .school: return "graduationcap.fill"
        case .atm: return "dollarsign.circle.fill"
        case .brewery: return "mug.fill"
        default: return "mappin.and.ellipse" // Default icon for unknown categories
        }
    }
    
    var color: Color {
        switch self {
        case .restaurant, .cafe, .bakery, .brewery: return .orange
        case .park, .gasStation: return .green
        case .hotel, .airport, .publicTransport, .carRental: return .purple
        case .hospital, .school, .atm: return .red
        default: return .gray
        }
    }
}


// MARK: - Main View
struct LogDrive: View {
    @EnvironmentObject var driveSessionManager: DriveSessionManager
    
    @EnvironmentObject var userDefaultsManager: UserDefaultsManager
    @EnvironmentObject var tripManager: TripDataManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var locationItems: [LocationItem] = [
        // Changed the initial item to be more generic, with dummy coordinates
        LocationItem(id: UUID(), name: "Add Starting Point", iconName: "location.fill", iconColor: .blue, latitude: 0, longitude: 0),
        LocationItem(id: UUID(), name: "Add Destination", iconName: "magnifyingglass", iconColor: .gray, latitude: 0, longitude: 0)
    ]
    
    // This will hold the item we are currently trying to find a new location for.
    @State private var itemToEdit: LocationItem?
    
    // State variables for the new UI elements
    @State private var estimatedHours:Int = 0
    @State private var estimatedMinutes:Int = 0
    @State private var totalDistance:String = "0.0 miles"
    
    // The state variable to control the list's edit mode
    // We now start in inactive mode to allow swipe actions
    @State private var isEditing: EditMode = .inactive
    
    let hours = Array(0...100)
    let minutes = Array(0...59)
    init(
        locationItems: [LocationItem]? = nil,
        estimatedHours: Int? = nil,
        estimatedMinutes: Int? = nil,
        totalDistance: String? = nil
    ) {
        let initialLocationItems: [LocationItem]
        if let locationItems = locationItems {
            initialLocationItems = locationItems
        } else {
            initialLocationItems = [
                LocationItem(id: UUID(), name: "Add Starting Point", iconName: "location.fill", iconColor: .blue, latitude: 0, longitude: 0),
                LocationItem(id: UUID(), name: "Add Destination", iconName: "magnifyingglass", iconColor: .gray, latitude: 0, longitude: 0)
            ]
        }
        let initialEstimatedHours: Int = estimatedHours ?? 0
        let initialEstimatedMinutes: Int = estimatedMinutes ?? 0
        let initialTotalDistance: String = totalDistance ?? "0.0 miles"
        
        _locationItems = State(initialValue: initialLocationItems)
        _estimatedHours = State(initialValue: initialEstimatedHours)
        _estimatedMinutes = State(initialValue: initialEstimatedMinutes)
        _totalDistance = State(initialValue: initialTotalDistance)
    }
    
    private func moveRow(source: IndexSet, destination: Int) {
        locationItems.move(fromOffsets: source, toOffset: destination)
    }
    
    private func deleteRow(at offsets: IndexSet) {
        locationItems.remove(atOffsets: offsets)
    }
    
    private func addStop() {
        // We now provide dummy coordinates for the new stop
        let newStop = LocationItem(id: UUID(), name: "Add Destination", iconName: "magnifyingglass", iconColor: .gray, latitude: 0, longitude: 0)
        // Insert the new stop before the last element if there is one, otherwise just append.
        let insertIndex = max(0, locationItems.count)
        locationItems.insert(newStop, at: insertIndex)
    }
    
    private func calculateTripDetails() async {
        // Filter out placeholder stops
        let validStops = locationItems.filter { $0.name != "Add Destination" && $0.latitude != 0 && $0.longitude != 0 }
        
        guard validStops.count >= 2 else {
            totalDistance = "0.0 miles"
            estimatedHours = 0
            estimatedMinutes = 0
            return
        }
        
        var accumulatedDistance: Double = 0
        var accumulatedTime: TimeInterval = 0
        
        for i in 0..<validStops.count - 1 {
            let from = validStops[i]
            let to = validStops[i + 1]
            
            let startCoord = CLLocationCoordinate2D(latitude: from.latitude, longitude: from.longitude)
            let endCoord = CLLocationCoordinate2D(latitude: to.latitude, longitude: to.longitude)
            
            let request = MKDirections.Request()
            request.source = MKMapItem(placemark: MKPlacemark(coordinate: startCoord))
            request.destination = MKMapItem(placemark: MKPlacemark(coordinate: endCoord))
            request.transportType = .automobile
            
            let directions = MKDirections(request: request)
            
            do {
                let response = try await directions.calculate()
                if let route = response.routes.first {
                    accumulatedDistance += route.distance
                    accumulatedTime += route.expectedTravelTime
                }
            } catch {
                print("Error calculating segment from \(from.name) to \(to.name): \(error.localizedDescription)")
                continue // Skip this segment but continue calculating others
            }
        }
        
        let distanceInMiles = accumulatedDistance / 1609.34 // meters to miles
        self.totalDistance = String(format: "%.1f miles", distanceInMiles)
        
        let durationInMinutes = Int(accumulatedTime / 60)
        self.estimatedHours = durationInMinutes / 60
        self.estimatedMinutes = durationInMinutes % 60
    }
    
    var body: some View {
        NavigationStack {
            List {
                
                ForEach(locationItems) { item in
                    HStack {
                        Image(systemName: item.iconName)
                            .font(.headline)
                            .foregroundColor(item.iconColor)
                            .frame(width: 30, height: 30)
                        Text(item.name)
                            .font(.title2)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                        .onTapGesture {
                            itemToEdit = item
                        }
                }
                // Use .onDelete for the red minus button
                .onDelete(perform: deleteRow)
                .onMove(perform: moveRow)
                Section("If your new stop doesn’t appear, tap 'Add Stop' again."){}
                // Section for the "Add Stop" button
                Section {
                    Button(action: addStop) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Add Stop")
                        }
                    }
                }
                
                // Show the trip details section only when there are at least two stops
                
                if locationItems.count >= 2 {
                    Section(header: Text("Trip Details")) {
                        // Estimated travel time picker with hours and minutes
                        Text("Estimated Travel Time")
                            .font(.body)
                        HStack {
                            
                            Spacer()
                            Picker("Hours", selection: $estimatedHours) {
                                ForEach(hours, id: \.self) { hour in
                                    Text("\(hour) hr").tag(hour)
                                }
                            }
                            .pickerStyle(.wheel)
                            .labelsHidden()
                            
                            Picker("Minutes", selection: $estimatedMinutes) {
                                ForEach(minutes, id: \.self) { minute in
                                    Text("\(minute) min").tag(minute)
                                }
                            }
                            .pickerStyle(.wheel)
                            .labelsHidden()
                        }
                        
                        // Total distance text field
                        HStack {
                            Text("Total Distance")
                                .font(.body)
                            Spacer()
                            TextField("", text: $totalDistance)
                                .disabled(true)
                                .multilineTextAlignment(.trailing)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            
            .listStyle(.insetGrouped)
            .navigationTitle("Log Drive")
            .environment(\.editMode, $isEditing) // Bind the list's edit mode to a state variable
            .toolbar {
             ToolbarItem(placement: .cancellationAction) {
             Button(role: .cancel) {
             dismiss()
             }
             }
             
                ToolbarItem(placement: .confirmationAction) {
                Button(role:.confirm) {
                // Filter out any "Add Destination" placeholders before saving
                    confrimDrive()
                }
                }
             
             // Replace EditButton() with a custom button
             ToolbarItem(placement: .navigationBarTrailing) {
             Button(isEditing == .active ? "Done" : "Edit/Reorder") {
             if isEditing == .inactive {
             withAnimation{
             isEditing = .active
             }
             } else {
             withAnimation{
             isEditing = .inactive
             }
             }
             }
             }
             }
             }
             
            // This modifier will run whenever locationItems changes, and it's a good place to trigger
            // a distance calculation in a real app.
            .onChange(of: locationItems) { _ in
                // Simulating a network call or calculation
                Task {
                    await calculateTripDetails()
                }
            }
            // When 'itemToEdit' is set, this sheet will appear
            .sheet(item: $itemToEdit) { item in
                // We pass a closure that the search view will call with the selected map item, icon name, and icon color.
                LocationSearchView { mapItem, iconName, iconColor in
                    // Find the index of the item we're editing
                    if let index = locationItems.firstIndex(where: { $0.id == item.id }) {
                        // Create a new, updated LocationItem to replace the old one, preserving the original id.
                        var updatedItem = locationItems[index]
                        updatedItem.name = mapItem.name ?? "Unknown Location"
                        
                        // We now store the coordinates as well
                        updatedItem.latitude = mapItem.placemark.coordinate.latitude
                        updatedItem.longitude = mapItem.placemark.coordinate.longitude
                        
                        let isStartingPoint = (index == 0)
                        if isStartingPoint {
                            updatedItem.iconName = "location.fill"
                            updatedItem.iconColor = .blue
                        } else {
                            updatedItem.iconName = iconName
                            updatedItem.iconColor = iconColor
                        }
                        
                        // Ensure id is preserved (redundant here but explicit)
                        updatedItem.id = item.id
                        
                        // Replace the old item with the new one to trigger a UI update.
                        locationItems[index] = updatedItem
                    }
                    itemToEdit = nil // Dismiss the sheet
                }
                .environmentObject(userDefaultsManager)
            }
        }
    func confrimDrive(){
        let savedLocations = locationItems.filter { $0.name != "Add Destination" }
        
        // Create a new Trip object with the current date and save it
        let totalMinutes = (estimatedHours * 60) + estimatedMinutes
        let newTrip = Trip(id: UUID(), date: Date(), minutes: totalMinutes, totalDistance: totalDistance, stops: savedLocations)
        tripManager.saveTrip(newTrip)
        driveSessionManager.stop()
        dismiss()
    }
    }
    
    
    // MARK: - Location Search View
    struct LocationSearchView: View {
        @Environment(\.dismiss) var dismiss
        @State private var searchText = ""
        @State private var searchResults: [MKMapItem] = []
        @EnvironmentObject var userDefaultsManager: UserDefaultsManager
        @StateObject private var locationFetcher = LocationFetcher()
        @State private var showLocationAlert = false
        // The closure now takes the selected map item, the icon name, and the color
        var onLocationSelected: (MKMapItem, String, Color) -> Void
        
        var body: some View {
            NavigationStack {
                VStack {
                    // Search bar
                    TextField("Search for a location...", text: $searchText)
                        .padding()
                        .frame(height: 45)
                        .background(.gray)
                        .cornerRadius(8)
                        .padding()
                        .onSubmit(performSearch) // Perform search when user presses return
                    // Pinned Section
                    
                    Button(action: {
                        handleMyLocationTapped()
                    }) {
                        HStack {
                            Image(systemName: "location.circle.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.blue)
                            VStack(alignment: .leading) {
                                Text("My Location")
                                    .fontWeight(.bold)
                                    .foregroundStyle(.black)
                                Text("Use your current location")
                                    .foregroundStyle(.gray)
                            }
                            Spacer()
                        }
                        .padding()
                    }
                    .alert(isPresented: $showLocationAlert) {
                        Alert(
                            title: Text("Location Permission Required"),
                            message: Text("To use your current location, please enable location access in Settings."),
                            primaryButton: .default(Text("Open Settings"), action: {
                                if let appSettings = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(appSettings)
                                }
                            }),
                            secondaryButton: .cancel()
                        )
                    }
                    
                    
                    
                    if let home = UserDefaultsManager().homeLocation {
                        
                        Button(action: {
                            onLocationSelected(mapItemFromLocationItem(home), home.iconName, home.iconColor)
                            dismiss()
                        }) {
                            HStack{
                                Image(systemName: "house.circle.fill")
                                    .font(.system(size: 40))
                                    .foregroundStyle(.cyan)
                                VStack{
                                    HStack{
                                        Text("Home")
                                            .fontWeight(.bold)
                                            .foregroundStyle(.black)
                                        Spacer()
                                    }
                                    HStack{
                                        Text(home.name)
                                            .foregroundStyle(.gray)
                                        Spacer()
                                    }
                                }
                            }
                            .padding()
                            
                        }
                        
                    } else {
                        
                        NavigationLink(destination: SetHomeGuide().environmentObject(userDefaultsManager)) {
                            HStack{
                                Image(systemName: "house.circle.fill")
                                    .font(.system(size: 40))
                                    .foregroundStyle(.cyan)
                                VStack{
                                    HStack{
                                        Text("Home")
                                            .fontWeight(.bold)
                                            .foregroundStyle(.black)
                                        Spacer()
                                    }
                                    HStack{
                                        Text("Set up home")
                                            .foregroundStyle(.blue)
                                        Spacer()
                                    }
                                }
                            }
                            .padding()
                            
                        }
                    }
                    // List of search results
                    List(searchResults, id: \.self) { result in
                        // Determine the icon and color based on the category for each row
                        let iconName = result.pointOfInterestCategory?.icon ?? "mappin.and.ellipse"
                        let iconColor = result.pointOfInterestCategory?.color ?? .gray
                        
                        Button(action: {
                            // Call the completion handler with the selected location and the pre-determined icon/color
                            onLocationSelected(result, iconName, iconColor)
                            dismiss() // Close the sheet
                        }) {
                            HStack {
                                Image(systemName: iconName)
                                    .font(.headline)
                                    .foregroundColor(iconColor)
                                    .frame(width: 30, height: 30)
                                VStack(alignment: .leading) {
                                    Text(result.name ?? "Unknown")
                                        .font(.headline)
                                    Text(result.placemark.title ?? "")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
                .navigationTitle("Find Location")
                .navigationBarTitleDisplayMode(.inline)
                .onAppear {
                    locationFetcher.requestLocationAccess()
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            dismiss()
                        }
                    }
                }
            }
            
        }
        private func handleMyLocationTapped() {
            let status = locationFetcher.authorizationStatus
            
            switch status {
            case .notDetermined:
                locationFetcher.requestLocationAccess()
                
            case .authorizedAlways, .authorizedWhenInUse:
                if let userLocation = locationFetcher.currentLocation {
                    let location = CLLocation(latitude: userLocation.coordinate.latitude, longitude: userLocation.coordinate.longitude)
                    let geocoder = CLGeocoder()
                    geocoder.reverseGeocodeLocation(location) { placemarks, error in
                        let placemark = placemarks?.first
                        let name = placemark?.name ?? "Current Location"
                        let fullAddress = [
                            placemark?.name,
                            placemark?.locality,
                            placemark?.administrativeArea
                        ].compactMap { $0 }.joined(separator: ", ")
                        
                        let placemarkForMapItem = MKPlacemark(coordinate: userLocation.coordinate)
                        let mapItem = MKMapItem(placemark: placemarkForMapItem)
                        mapItem.name = fullAddress.isEmpty ? name : fullAddress
                        
                        onLocationSelected(mapItem, "location.circle.fill", .blue)
                        dismiss()
                    }
                }
                
            case .denied, .restricted:
                showLocationAlert = true
                
            @unknown default:
                showLocationAlert = true
            }
        }
        func mapItemFromLocationItem(_ location: LocationItem) -> MKMapItem {
            let placemark = MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: location.latitude, longitude: location.longitude))
            let mapItem = MKMapItem(placemark: placemark)
            mapItem.name = location.name
            return mapItem
        }
        private func performSearch() {
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = searchText
            
            let search = MKLocalSearch(request: request)
            search.start { response, error in
                if let response = response {
                    self.searchResults = response.mapItems
                }
            }
        }
    }

    
// MARK: - Previews
struct LogDrive_Previews: PreviewProvider {
    // We create a mock trip manager for the preview
    static private var mockTripManager = TripDataManager(userDefaultsManager: UserDefaultsManager())
    
    static var previews: some View {
        // A simple NavigationStack to hold our main views
        LogDrive()
            .environmentObject(mockTripManager)
            .environmentObject(UserDefaultsManager())
            .environmentObject(DriveSessionManager())
        
    }
}
extension Array where Element: Identifiable {
    func index(for element: Element) -> Int? {
        firstIndex(where: { $0.id == element.id })
    }
}

