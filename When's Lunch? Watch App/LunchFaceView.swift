//
//  LunchFaceView.swift
//  When's Lunch?
//
//  Created by Jesse Macbook Clark on 9/5/25.
//


import SwiftUI
import WatchKit

struct LunchFaceView: View {
    @State private var distorted = false
    @State private var rotation: Double = 0.0
    
    // Timer to drive rotation
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        ZStack {
            // Background bezel (stable or distorted)
            Image(distorted ? "earth_bezel_distorted" : "earth_bezel_stable")
                .resizable()
                .scaledToFit()
                .rotationEffect(.degrees(rotation))
                .animation(.easeInOut(duration: 0.5), value: distorted)
            
            // Central void
            Circle()
                .fill(Color.black)
                .frame(width: 80, height: 80)
            
            // Lunch hand
            ArrowShape()
                .fill(Color.orange)
                .frame(width: 150, height: 20)
                .rotationEffect(.degrees(rotation))
                .overlay(
                    Text("LUNCH!")
                        .font(.caption)
                        .bold()
                        .foregroundColor(.white)
                        .rotationEffect(.degrees(-rotation)) // keeps text upright
                        .offset(x: 60)
                )
        }
        .onReceive(timer) { _ in
            // Rotate once per 24h
            let secondsInDay: Double = 24 * 60 * 60
            let now = Date()
            let utcSeconds = now.timeIntervalSince1970.truncatingRemainder(dividingBy: secondsInDay)
            rotation = (utcSeconds / secondsInDay) * 360.0
        }
        .onTapGesture {
            distorted.toggle()
        }
    }
}

struct ArrowShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let tip = CGPoint(x: rect.maxX, y: rect.midY)
        let baseTop = CGPoint(x: rect.minX, y: rect.minY)
        let baseBottom = CGPoint(x: rect.minX, y: rect.maxY)
        path.move(to: tip)
        path.addLine(to: baseTop)
        path.addLine(to: baseBottom)
        path.closeSubpath()
        return path
    }
}

struct LunchFaceView_Previews: PreviewProvider {
    static var previews: some View {
        LunchFaceView()
    }
}
