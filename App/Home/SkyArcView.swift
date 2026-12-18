import FalahCore
import SwiftUI

/// The sky behind the farm. Its colours follow the prayer times: dawn, day, afternoon, sunset and night.
struct SkyView: View {
    let sky: HomeState.Sky

    var body: some View {
        LinearGradient(colors: Self.colors(sky), startPoint: .top, endPoint: .bottom)
            .animation(.easeInOut(duration: 0.8), value: sky)
            .accessibilityHidden(true)
    }

    static func colors(_ sky: HomeState.Sky) -> [Color] {
        switch sky {
        case .dawn: [Color(hex: 0x2B3A67), Color(hex: 0x8A6E8F), Color(hex: 0xE9A27C), Color(hex: 0xF1D3B3)]
        case .day: [Color(hex: 0xA9D6EE), Color(hex: 0xD4EAF0), Color(hex: 0xEEF2E8)]
        case .afternoon: [Color(hex: 0xF6D9A8), Color(hex: 0xF3E3C2), Color(hex: 0xE6EBE2), Color(hex: 0xDCE7E2)]
        case .sunset: [Color(hex: 0xE9785A), Color(hex: 0xF2A777), Color(hex: 0xF6CFA6), Color(hex: 0xEADBC8)]
        case .night: [Color(hex: 0x0E1B33), Color(hex: 0x1B2C4A), Color(hex: 0x3B3F5C), Color(hex: 0x5A5470)]
        }
    }

    /// The header's text colour on this sky.
    static func ink(_ sky: HomeState.Sky) -> Color {
        sky == .dawn || sky == .night ? Color(hex: 0xF4F1E6) : Theme.ink
    }
}

/// The five prayers as stops on an arc across the sky, Fajr first in the reading direction, with the sun (or
/// the moon at night) where the time of day is.
struct SkyArcView: View {
    let stops: [HomeState.Stop]
    let sunPosition: Double
    let sky: HomeState.Sky
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let ink = SkyView.ink(sky)
            ZStack {
                Path { path in
                    path.move(to: point(0, width: width))
                    for index in 1...4 { path.addLine(to: point(Double(index), width: width)) }
                }
                .stroke(ink.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [3, 5]))

                if sky == .night {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Color(hex: 0xF6E9C4))
                        .position(x: x(4.15, width: width), y: 14)
                } else {
                    // Just above the arc, so it clears the stops' dots and names as it passes them, and low
                    // enough at its highest to stay under the header's dates.
                    let sun = point(sunPosition, width: width)
                    Circle().fill(Color(hex: 0xF7C65A).opacity(0.3)).frame(width: 34, height: 34)
                        .position(x: sun.x, y: sun.y - Self.sunLift)
                    Circle().fill(sky == .sunset ? Color(hex: 0xF06B3C) : Color(hex: 0xF2B23C))
                        .frame(width: 22, height: 22)
                        .position(x: sun.x, y: sun.y - Self.sunLift)
                }

                ForEach(Array(stops.enumerated()), id: \.element.id) { index, stop in
                    let spot = point(Double(index), width: width)
                    let due = stop.segment == .due
                    Circle()
                        .fill(Self.fill(stop.segment))
                        .overlay(Circle().strokeBorder(due ? Theme.palm : .white.opacity(0.9), lineWidth: due ? 3 : 2))
                        .frame(width: due ? 18 : 14, height: due ? 18 : 14)
                        .position(spot)
                    Text(stop.name)
                        .font(Theme.text(11.5, .semibold))
                        .foregroundStyle(ink)
                        .fixedSize()
                        .position(x: spot.x, y: spot.y + 18)
                }
            }
            // Positions are worked out for each direction below, so draw without mirroring.
            .environment(\.layoutDirection, .leftToRight)
        }
        // The prayers strip below says the same with each prayer's status.
        .accessibilityHidden(true)
    }

    /// How far above the arc the sun's centre sits: its radius and a due stop's radius, so they just meet.
    static let sunLift: CGFloat = 20

    private func x(_ position: Double, width: CGFloat) -> CGFloat {
        let inset: CGFloat = 40
        let along = inset + CGFloat(position) * (width - inset * 2) / 4
        return direction == .rightToLeft ? width - along : along
    }

    private func point(_ position: Double, width: CGFloat) -> CGPoint {
        // The top of the arc sits 28 pt down, so the sun, 20 pt above it, stays below the header.
        let rise = sin(min(max(position, 0), 4) / 4 * .pi) * 30
        return CGPoint(x: x(position, width: width), y: 58 - rise)
    }

    static func fill(_ segment: RingSegment) -> Color {
        switch segment {
        case .onTime: Theme.palm
        case .late: Theme.lateRing
        case .due: .white
        case .upcoming: .white.opacity(0.55)
        case .missed: Theme.missed
        }
    }
}
