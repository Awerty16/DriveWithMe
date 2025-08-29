//
//  Settings.swift
//  RideBuddy
//
//  Created by Aiden Mathew on 8/1/25.
//

import SwiftUI
import UniformTypeIdentifiers
struct PlainSpeedometerGaugeStyle: GaugeStyle {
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
                
                Text("Hours")
                    .font(.system(.body, design: .rounded))
                    .bold()
                    .foregroundColor(.gray)
               
                    
            }

        }
        .frame(width: 250, height: 250)

    }

}
struct Settings: View {
    @EnvironmentObject var userDefaultsManager: UserDefaultsManager
    @EnvironmentObject var tripManager: TripDataManager
    @State var progress = 0.0
    
      @State private var showExporter = false
      @State private var showImporter = false
      @State private var documentToExport = TripExportDocument(trips: [])
    @State private var importSuccess = false
    @State private var exportSuccess = false
    @State private var importError: String?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack{
            List{
                Section("Adjust Driving Goal"){
                    HStack{
                        Spacer()
                        Gauge(value: progress, in: 0...Double(userDefaultsManager.drivingGoal)) {
                            Image(systemName: "gauge.medium")
                                .font(.system(size: 50.0))
                        } currentValueLabel: {
                            Text("\(userDefaultsManager.drivingGoal.formatted(.number))")
                            
                        }
                        .gaugeStyle(PlainSpeedometerGaugeStyle())
                        .padding()
                        Spacer()
                    }
                    Slider(
                        value: Binding<Double>(
                            get: { Double(userDefaultsManager.drivingGoal) },
                            set: { userDefaultsManager.drivingGoal = Int($0.rounded()) }
                        ),
                        in: 1...100
                    )
                }
            
                Section("Total driving recorded"){
                   
                        Text("\(userDefaultsManager.minutesRecorded/60) hours and \(userDefaultsManager.minutesRecorded%60) minutes")
                        
                    
                }
                Section("Saved Adresses"){
                   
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
                                        Text("Setup/Change home")
                                            .foregroundStyle(.blue)
                                        Spacer()
                                    }
                                }
                              
                            }
                            .padding()
                      
                    }
                    Text("Current Address: \(userDefaultsManager.homeLocation?.name ?? "Not Set")")
                }
                Section("Saved Data"){
                    Button("Export Trips") {
                        documentToExport = TripExportDocument(trips: tripManager.savedTrips)
                        showExporter = true
                    }
                    .fileExporter(
                        isPresented: $showExporter,
                        document: documentToExport,
                        contentType: .json,
                        defaultFilename: "TripsBackup"
                    ) { result in
                        switch result {
                        case .success(let url):
                            print("Exported to \(url)")
                            exportSuccess = true
                        case .failure(let error):
                            print("Export failed: \(error.localizedDescription)")
                            importError = "Export failed: \(error.localizedDescription)"
                        }
                    }
                    
                    Button("Import Trips") {
                        showImporter = true
                    }
                    .fileImporter(
                        isPresented: $showImporter,
                        allowedContentTypes: [.json],
                        allowsMultipleSelection: false
                    ) { result in
                        do {
                            guard let url = try result.get().first else {
                                importError = "No file selected."
                                return
                            }

                            // Access the file securely
                            guard url.startAccessingSecurityScopedResource() else {
                                importError = "Unable to access file due to sandbox restrictions."
                                return
                            }
                            defer { url.stopAccessingSecurityScopedResource() }

                            try tripManager.importTrips(from: url, merge: true)
                            importSuccess = true
                        } catch {
                            print("Import failed: \(error.localizedDescription)")
                            importError = "Import failed: \(error.localizedDescription)"
                        }
                    }
                    }
                }
            }
        
        .navigationTitle("Settings")
        .onAppear{
            
            progress = Double(userDefaultsManager.minutesRecorded) / 60.0
        }
        .onChange(of: userDefaultsManager.drivingGoal){
            print("minutes recorded = \(userDefaultsManager.minutesRecorded)")
            progress = Double(userDefaultsManager.minutesRecorded) / 60.0
            print("progress = \(progress)")
        }
        .alert("Trips Imported", isPresented: $importSuccess) {
            Button("OK", role: .cancel) {}
        }
        .alert("Trips Exported", isPresented: $exportSuccess) {
            Button("OK", role: .cancel) {}
        }
        .alert("Import Error", isPresented: Binding<Bool>(
            get: { importError != nil },
            set: { _ in importError = nil })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(importError ?? "Unknown error")
        }
        .toolbar{
            ToolbarItem(placement:.topBarLeading){
                Button(role:.close){
                    dismiss()
                }
            }
            ToolbarItem(placement:.topBarTrailing){
                Button(role:.confirm){
                    dismiss()
                }
            }
        }
    }
}

#Preview {
    let ud = UserDefaultsManager()
    NavigationStack{
        Settings()
            .environmentObject(ud)
            .environmentObject(TripDataManager(userDefaultsManager: ud))
    }
}
