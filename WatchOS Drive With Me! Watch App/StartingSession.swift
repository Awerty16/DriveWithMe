//
//  StartingSession.swift
//  WatchOS Drive With Me! Watch App
//
//  Created by Aiden Mathew on 8/12/25.
//

import SwiftUI
struct SessionEnded: View {
    @State var showStart = false
    var body: some View {
        NavigationStack {
            VStack{
                ZStack{
                   Image(systemName: "xmark")
                        .font(.system(size: 40))
                        .foregroundStyle(.red)
                    Image(systemName: "iphone")
                        .font(.system(size: 100))
                    
                }
                Text("Session Ended.")
                Text("Start a new one?")
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                Button{
                    showStart = true
                }label:{
                    HStack{
                        Image(systemName:"play")
                        Text("Start!")
                    }
                }
                .buttonStyle(.glass)
            }
            .ignoresSafeArea(edges:.bottom)
        }
        
        .navigationDestination(isPresented: $showStart) {
            StartingSession()
        }
       
    }
    
}
struct StartingSession: View {
    var body: some View {
        NavigationStack {
            VStack{
                ZStack{
                    ProgressView()
                    Image(systemName: "iphone")
                        .font(.system(size: 100))
                    
                }
                Text("Attemping to start session on iPhone")
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                    .onAppear{
                        WatchSessionManager.shared.sendInstantCommand(["startSession": true])
                    }
            }
        }
    }
}

#Preview {
    NavigationStack{
        SessionEnded()
    }
}
