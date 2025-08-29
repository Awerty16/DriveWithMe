//
//  SetGoals.swift
//  RideBuddy
//
//  Created by Aiden Mathew on 8/1/25.
//

import SwiftUI

struct SetGoals: View {
    @State var hours = Array(1...1000)
    @EnvironmentObject var userDefaultsManager: UserDefaultsManager
    @State var showFinishSetup = false
    var body: some View {
        NavigationStack{
            VStack{
                HStack{
                    Image(systemName: "gauge.with.dots.needle.67percent")
                        .font(.system(size:150))
                        .foregroundStyle(.purple)
                    Spacer()
                }
                HStack{
                    VStack{
                        HStack{
                            Text("Now, set your")
                                .font(.system(size: 50))
                                .fontWeight(.heavy)
                                .multilineTextAlignment(.leading)
                            Spacer()
                        }
                        HStack{
                            Text("Goals.")
                                .font(.system(size: 50))
                                .fontWeight(.heavy)
                                .multilineTextAlignment(.leading)
                                .foregroundStyle(.indigo)
                            Spacer()
                        }
                    }
                    Spacer()
                   
                }
                .padding(.bottom)
                HStack{
                    Spacer()
                    Gauge(value: 100, in: 0...Double(userDefaultsManager.drivingGoal)) {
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
                .padding()
            
            
                Text("Pick how many hours you want to drive.")
                    .foregroundStyle(.indigo)
                    .fontWeight(.bold)
                
                  
                Spacer()
                Button{
                    showFinishSetup = true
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
            }
        }
        .navigationDestination(isPresented: $showFinishSetup) {
                        Permissions()
                .environmentObject(userDefaultsManager)
                    }
        .toolbar{
    
        }
    }
}

#Preview {
    SetGoals()
        .environmentObject(UserDefaultsManager())
}
