//
//  MercatorBezelView.swift
//  When's Lunch?
//
//  Created by Jesse Macbook Clark on 9/5/25.
//

import SwiftUI

// MARK: - Main View

struct MercatorBezelView: View {
    // Config
    var bezelAssetName: String = "mercator-circle"
    var handColor: Color = .white
    var numbersColor: Color = .white
    var shadingOpacity: Double = 0.45
    var showSecondHand: Bool = false

    @State private var showLocalTimes = false
    @State private var showInfo = false

    var body: some View {
        ZStack {
            // DEBUG BACKGROUND
            Color.gray.opacity(0.2)   // 👈 faint background behind everything

            FaceLayer(
                bezelAssetName: bezelAssetName,
                handColor: handColor,
                numbersColor: numbersColor,
                shadingOpacity: shadingOpacity,
                showSecondHand: showSecondHand,
                showLocalTimes: $showLocalTimes
            )

            TopRightInfoButton()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea()
        .sheet(isPresented: $showInfo) { InfoSheetView() }
    }
}

// MARK: - Square face layer only
private struct FaceLayer: View {
    var bezelAssetName: String
    var handColor: Color
    var numbersColor: Color
    var shadingOpacity: Double
    var showSecondHand: Bool
    @Binding var showLocalTimes: Bool

    // 👇 One place to tweak everything
    private struct Knobs {
        // Hand & numbers
        var handColor: Color = .white
        var numberColor: Color = .white
        var numberWeight: Font.Weight = .semibold
        var numberDesign: Font.Design = .rounded
        var numberSizeFactor: CGFloat = 0.08   // relative to side

        // Layout radii
        var imageRadius: CGFloat  = 0.95       // globe size vs. side
        var numberRadius: CGFloat = 0.48       // label ring vs. side

        // Shading (opposite the hand)
        var shadeSpan: CGFloat    = 0.45       // width (0–1 of circle)
        var shadeFuzz: CGFloat    = 0.046      // edge softness (0–1)
        var shadeOpacity: CGFloat = 0.50       // darkness (0–1)

        // Convenience
        func numberFont(for side: CGFloat) -> Font {
            .system(size: side * numberSizeFactor,
                    weight: numberWeight,
                    design: numberDesign)
        }
    }

    // Instance with defaults (edit here as you like)
    private let K = Knobs()

    var body: some View {
        TimelineView(.periodic(from: .now, by: showSecondHand ? 1 : 30)) { context in
            let nowUTC = context.date
            let lunchAngleCW = MercatorBezelView.lunchAngleClockwise(forUTC: nowUTC)

            GeometryReader { g in
                let side = min(g.size.width, g.size.height)
                let numFont = K.numberFont(for: side)

                ZStack {
                    // Globe image size comes from knob
                    Image(bezelAssetName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: side * K.imageRadius,
                               height: side * K.imageRadius)

                    // Shading uses knobs
                    let start = 0.5 - K.shadeSpan/2
                    let end   = 0.5 + K.shadeSpan/2
                    let gradient = Gradient(stops: [
                        .init(color: .clear, location: max(0, start - K.shadeFuzz)),
                        .init(color: .black.opacity(K.shadeOpacity), location: start),
                        .init(color: .black.opacity(K.shadeOpacity), location: end),
                        .init(color: .clear, location: min(1, end + K.shadeFuzz))
                    ])

                    Circle()
                        .fill(AngularGradient(gradient: gradient, center: .center))
                        .rotationEffect(.radians(Double(-lunchAngleCW + .pi / 2 + .pi))) // opposite the hand
                        .blendMode(.multiply)
                        .allowsHitTesting(false)
                        .frame(width: side, height: side)

                    // Perimeter labels: color, font, and radius from knobs
                    PerimeterLabelsView(
                        side: side,
                        color: K.numberColor,
                        font: numFont,
                        radiusFactor: K.numberRadius,
                        showLocalTimes: showLocalTimes,
                        utcDate: nowUTC
                    )
                    .allowsHitTesting(false)

                    // Lunch hand color from knobs
                    LunchHandView(side: side,
                                  angleCW: lunchAngleCW,
                                  color: K.handColor)
                        .allowsHitTesting(false)

                    // Face tap to toggle local times
                    Circle()
                        .strokeBorder(Color.clear, lineWidth: 1)
                        .contentShape(Circle())
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showLocalTimes.toggle()
                            }
                        }
                }
                .frame(width: side, height: side)
                .position(x: g.size.width/2, y: g.size.height/2)
            }
        }
    }
}

// MARK: - Angle Math

private extension MercatorBezelView {
    /// Where on the map is it "12:00 local" right now?
    /// We define 12:00 at Greenwich on the dial (north/up). For UTC time t (in hours),
    /// the longitude where local time == 12 is λ = (12 - tUTC)*15° EAST.
    /// Convert longitude to *clockwise* radians from 12 o'clock.
    static func lunchAngleClockwise(forUTC date: Date) -> CGFloat {
        let t = utcHoursFraction(date) // [0,24)
        let lonDeg = (12.0 - t) * 15.0 // east positive
        let thetaCCW = degToRad(-lonDeg) // map east→clockwise, convert to CCW by negating
        // Our dial uses 0 at 12 o'clock; SwiftUI positive angles are CCW.
        // We want CW radians from up: that is simply -thetaCCW.
        return -thetaCCW
    }

    static func utcHoursFraction(_ date: Date) -> CGFloat {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let comps = calendar.dateComponents([.hour, .minute, .second], from: date)
        let h = CGFloat(comps.hour ?? 0)
        let m = CGFloat(comps.minute ?? 0)
        let s = CGFloat(comps.second ?? 0)
        return h + m/60.0 + s/3600.0
    }

    static func degToRad(_ d: CGFloat) -> CGFloat { d * .pi / 180.0 }
}

// MARK: - Lunch Hand

private struct LunchHandView: View {
    let side: CGFloat
    let angleCW: CGFloat  // radians, 0 at up, CW+
    let color: Color

    var body: some View {
        let radius = side * 0.47
        let thickness = max(2, side * 0.012)

        Rectangle()
            .fill(color)
            .frame(width: thickness, height: radius)
            .cornerRadius(thickness/2)
            .offset(y: -radius/2)
            .rotationEffect(.radians(Double(-angleCW))) // SwiftUI CCW+, so invert
            .shadow(color: .black.opacity(0.35), radius: thickness, x: 0, y: 0)
    }
}

// MARK: - Perimeter Labels (hours or local times)

private struct PerimeterLabelsView: View {
    let side: CGFloat
    let color: Color
    let font: Font
    let radiusFactor: CGFloat
    let showLocalTimes: Bool
    let utcDate: Date

    var body: some View {
        let radius = side * radiusFactor
        ZStack {
            ForEach(0..<12) { i in
                let angle = 2 * .pi * CGFloat(i) / 12.0
                let pos = polar(center: CGPoint(x: side/2, y: side/2),
                                r: radius,
                                angleCCW: angle)
                Group {
                    if showLocalTimes {
                        LocalTimeLabel(utcDate: utcDate, hoursOffset: i)
                    } else {
                        Text(hourString(i))
                            .font(font)
                            .foregroundStyle(color.opacity(0.95))
                    }
                }
                .position(pos)
            }
        }
    }

    private func hourString(_ i: Int) -> String {
        let h = (i == 0) ? 12 : i
        return String(h)
    }

    private func polar(center: CGPoint, r: CGFloat, angleCCW: CGFloat) -> CGPoint {
        CGPoint(
            x: center.x + r * sin(angleCCW),
            y: center.y - r * cos(angleCCW)
        )
    }
}


private struct LocalTimeLabel: View {
    let utcDate: Date
    let hoursOffset: Int // 0..11 (multiples of +1h from Greenwich around the dial)

    var body: some View {
        let local = utcDate.addingTimeInterval(TimeInterval(hoursOffset) * 3600)
        Text(Self.hhmm(local))
            .font(.system(.caption2, design: .monospaced))
            .foregroundStyle(.yellow.opacity(0.95))
            .padding(.horizontal, 2)
            .background(Color.black.opacity(0.35).blur(radius: 0.5))
            .clipShape(RoundedRectangle(cornerRadius: 3))
    }

    static func hhmm(_ date: Date) -> String {
        var f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(secondsFromGMT: 0) // we’re adding offsets manually
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }
}

// MARK: - Info Sheet

private struct InfoSheetView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("When’s Lunch?")
                    .font(.title2).bold()
                Text("""
                     • 12 o’clock at the top is Greenwich (UTC).  
                     • The hand points to where it’s **lunch (12:00)** right now.  
                     • Tap the face to switch **numbers ⇄ local times** around the world.  
                     • The darker half indicates the opposite side of the world from “lunch.”
                     """)
                    .font(.footnote)
                Text("Why this design?")
                    .font(.headline)
                Text("""
                     It’s a single, shared clock. Seeing times laid out on the world—rather than by city/time zone—reveals how arbitrary zones are and how simple a universal reference could be.
                     """)
                    .font(.footnote)
            }
            .padding()
        }
    }
}

#Preview {
    MercatorBezelView()
}

