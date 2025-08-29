//
//  ContentView.swift
//  WatchOS Drive With Me! Watch App
//
//  Created by Aiden Mathew on 8/8/25.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("Hello, world!")
        }
        .onAppear{
            
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
