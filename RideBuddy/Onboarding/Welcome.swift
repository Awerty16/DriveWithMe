//
//  Welcome.swift
//  RideBuddy
//
//  Created by Aiden Mathew on 8/1/25.
//

import SwiftUI

struct Welcome: View {
    @EnvironmentObject var userDefaultsManager: UserDefaultsManager
    @State   var showSetGoals = false
    var body: some View {
        NavigationStack{
            VStack{
                HStack{
                    Image("AppIconImage")
                        .resizable()
                        .frame(width: 150,height: 150)
                    Spacer()
                }
                HStack{
                    VStack{
                        Text("Welcome to ")
                            .font(.system(size: 50))
                            .fontWeight(.heavy)
                            .multilineTextAlignment(.leading)
                        Text("Drive with me!")
                            .font(.system(size: 50))
                            .fontWeight(.heavy)
                            .multilineTextAlignment(.leading)
                            .foregroundStyle(.indigo)
                    }
                    Spacer()
                   
                }
                .padding(.bottom)
                //features
                HStack{
                    VStack{
                        HStack{
                            Image(systemName: "checklist")
                                .font(.system(size: 40))
                                .foregroundStyle(.indigo)
                            Text("Easily log and review all your driving hours to stay on top of your progress and reach your goals.")
                                .foregroundStyle(.gray)
                                .multilineTextAlignment(.leading)
                        }
                        
                        HStack{
                            Image(systemName: "car.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.indigo)
                            Text("Drive with Me! will automatically detect when you’re driving and send you reminders for seamless tracking.")
                                .foregroundStyle(.gray)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(.vertical)
                        HStack{
                            Image(systemName: "clock")
                                .font(.system(size: 40))
                                .foregroundStyle(.indigo)
                            Text("Review detailed logs and routes of your past drives, helping you monitor improvement and stay organized.")
                                .foregroundStyle(.gray)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    Spacer()
                }
                Spacer()
                Button{
                    showSetGoals = true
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
        .navigationDestination(isPresented: $showSetGoals) {
                        SetGoals()
                .environmentObject(userDefaultsManager)
                    }
        .toolbar{
    
        }
        
       
    }
}

#Preview {
    NavigationStack{
        Welcome()
            .environmentObject(UserDefaultsManager())
    }

}
