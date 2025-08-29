//
//  ContinueSetupOniPhone.swift
//  WatchOS Drive With Me! Watch App
//
//  Created by Aiden Mathew on 8/9/25.
//

import SwiftUI

struct ContinueSetupOniPhone: View {
    @Binding var shouldDismiss:Bool
    var body: some View {
        NavigationStack {
            VStack{
                HStack(spacing:-15){
                    
                    Image(systemName: "iphone")
                        .font(.system(size: 80))
                    Image("AppIconImage")
                        .resizable()
                        .frame(width: 45,height: 45)
                        .padding(.top,30)
                    
                }
                
                Text("To Use Drive With Me!, please continue setup on your iPhone.")
                    .multilineTextAlignment(.center)
                Spacer()
                NavigationLink("Already Setup the iPhone app?") {
                    RestoreInfo(shouldDismiss: $shouldDismiss)
                }
                .buttonStyle(.plain)
                .font(.caption)
                
                .multilineTextAlignment(.center)
            }
            .ignoresSafeArea(edges:.bottom)
        }
    }
}
struct RestoreInfo: View {
    @Environment(\.dismiss) var dismiss
    @Binding var shouldDismiss:Bool
    var body: some View {
        ScrollView {
            VStack{
                ZStack{
                    ProgressView()
                    Image(systemName: "iphone")
                        .font(.system(size: 100))
                    
                }
                
                Text("Gathering info from iPhone")
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                    .padding(.bottom)
                Text("This screen will automatically advance if you've set up the iPhone app before. To speed up the process, please open the iPhone app. If not, please try again later, or export your trips and reinstall the app.")
                    .multilineTextAlignment(.center)
                 
                
            }
            .ignoresSafeArea()
        }
        .onChange(of:shouldDismiss){
            if shouldDismiss{
                dismiss()
            }
        }
        .onAppear{
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                WatchSessionManager.shared.sendData(["RestoreInfo" : true])
            }
        }
    }
}

#Preview {
    NavigationStack{
        ContinueSetupOniPhone(shouldDismiss: .constant(false))
    }
}

