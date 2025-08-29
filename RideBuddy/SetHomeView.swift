//
//  SetHomeView.swift
//  RideBuddy
//
//  Created by Aiden Mathew on 8/2/25.
//

import SwiftUI
import MapKit

struct SetHomeGuide: View {
    @State var showSetHomeView = false
    @EnvironmentObject var userDefaultsManager: UserDefaultsManager
    var body: some View {
        NavigationStack{
            VStack{
                ZStack{
                    
                    Map()
                        .cornerRadius(10)
                        .frame(height: 500)
                        .padding()
                    Image(systemName: "house.circle.fill")
                        .font(.system(size: 150))
                        .foregroundStyle(.cyan)
                }
                
                Text("Set your home adress.")
                    .font(.system(size: 37))
                    .fontWeight(.heavy)
                    .multilineTextAlignment(.center)
                Text("This will help you do this and that")
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.center)
                Spacer()
                Button{
                    showSetHomeView = true
                }label:{
                    Text("Continue")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(.white)
                        .frame(height: 55)
                        .background(.blue)
                        .cornerRadius(50)
                    
                }
                
                .buttonStyle(.glass)
                .navigationDestination(isPresented: $showSetHomeView) {
                    SetHomeView()
                        .environmentObject(userDefaultsManager)
                    
                }
            }
        }
    }
}

struct SetHomeView: View {
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""
    @State private var results: [MKMapItem] = []
    @EnvironmentObject var userDefaultsManager: UserDefaultsManager

    var body: some View {
        NavigationStack {
            VStack {
                TextField("Search home location...", text: $searchText)
                    .padding()
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(8)
                    .padding(.horizontal)
                    .onSubmit(performSearch)

                List(results, id: \.self) { result in
                    Button {
                        // Create LocationItem and save to UserDefaultsManager
                        let locationItem = LocationItem(
                            id: UUID(), name: result.name ?? "Home",
                            iconName: "house.fill",
                            iconColor: .blue,
                            latitude: result.placemark.coordinate.latitude,
                            longitude: result.placemark.coordinate.longitude
                        )
                        userDefaultsManager.homeLocation = locationItem
                        dismiss()
                    } label: {
                        VStack(alignment: .leading) {
                            Text(result.name ?? "Unknown")
                            Text(result.placemark.title ?? "")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Set Home")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role:.confirm) {
                        dismiss()
                        dismiss()
                    }
                }
            }
        }
    }

    private func performSearch() {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = searchText
        let search = MKLocalSearch(request: request)
        search.start { response, error in
            if let response = response {
                results = response.mapItems
            }
        }
    }
}
#Preview {
    NavigationStack{
        SetHomeGuide()
            .environmentObject(UserDefaultsManager())
    }
}
