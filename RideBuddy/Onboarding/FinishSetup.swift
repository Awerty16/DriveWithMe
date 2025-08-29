//
//  FinishSetup.swift
//  RideBuddy
//
//  Created by Aiden Mathew on 8/1/25.
//

import SwiftUI

struct FinishSetup: View {
    @State private var animate = false
    @EnvironmentObject var userDefaultsManager: UserDefaultsManager
    var body: some View {
        NavigationStack{
            VStack{
                HStack{
                    Image(systemName:"checkmark.circle")
                        .symbolEffect(.drawOn.individually, isActive: animate)
                        .font(.system(size: 150))
                        .foregroundStyle(.green)
                 
                    Spacer()
                }
                HStack{
                    VStack{
                        HStack{
                            Text("Great,")
                                .font(.system(size: 50))
                                .fontWeight(.heavy)
                                .multilineTextAlignment(.leading)
                            Spacer()
                        }
                        HStack{
                            Text("Your all set!")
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
                    Text("Next Steps")
                        .fontWeight(.heavy)
                        .foregroundStyle(.indigo)
                    Spacer()
                }
                //features
                HStack{
                    VStack{
                        HStack{
                            Image(systemName: "play.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.indigo)
                            Text("Tap the play button on the Home screen to start tracking your driving time.")
                                .foregroundStyle(.gray)
                                .multilineTextAlignment(.leading)
                        }
                        
                        HStack{
                            Image(systemName: "checklist")
                                .font(.system(size: 40))
                                .foregroundStyle(.indigo)
                            Text("Missed a drive? Use the log button to manually add your driving sessions.")
                                .foregroundStyle(.gray)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(.vertical)
                        HStack{
                            Image(systemName: "gearshape")
                                .font(.system(size: 40))
                                .foregroundStyle(.indigo)
                            Text("You can update your goals anytime in the Settings section.")
                                .foregroundStyle(.gray)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    Spacer()
                }
                Spacer()
                Button{
                    userDefaultsManager.FirstTimeUser = false
                }label:{
                    Text("Finish!")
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
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                animate = true
            }
        }
    }
}

#Preview {
    NavigationStack{
        FinishSetup()
            .environmentObject(UserDefaultsManager())
    }
}
