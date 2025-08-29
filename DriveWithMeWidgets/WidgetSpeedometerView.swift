//
//  WidgetSpeedometerView.swift
//  Drive With Me!
//
//  Created by Aiden Mathew on 8/7/25.
//

import SwiftUI

struct SpeedometerGaugeStyle: GaugeStyle {
    var entry: Provider.Entry
    var frameHeight: Int
    var frameWidth: Int
    
    init(entry: Provider.Entry, frameHeight: Int, frameWidth: Int) {
        self.entry = entry
        self.frameHeight = frameHeight
        self.frameWidth = frameWidth
    }
    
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
                Spacer()
                configuration.currentValueLabel
                    .foregroundColor(.gray)
                    .padding(.top)
               
                Text("Hours")
                    .font(.system(.body, design: .rounded))
                    .bold()
                    .foregroundColor(.gray)
                HStack{
                    VStack{
                        Divider()
                            .frame(width: 10)
                    }
                    Text("and")
                        .font(.system(.body, design: .rounded))
                        .bold()
                        .foregroundColor(.gray)
                    VStack{
                        Divider()
                            .frame(width: 10)
                    }
                }
                //minutes recorded in here
                Text("\(entry.minutesRecorded % 60) Minutes")
                    .font(.system(.body, design: .rounded))
                    .bold()
                    .foregroundColor(.gray)
                    
            }

        }
        .frame(width: CGFloat(frameWidth), height: CGFloat(frameHeight))
    }

}
