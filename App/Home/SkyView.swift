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

/// The sun crossing a little sky in the header's empty corner, beside the dates and clear of the farm, from
/// Fajr's side to Isha's in the reading direction, where the time of day is; the moon at night. The prayers' names and times are in the cards below, so the sky shows
/// only the sun (Meshari, 2026-12-19).
struct SunView: View {
    let sunPosition: Double
    let sky: HomeState.Sky
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack {
                if sky == .night {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Color(hex: 0xF6E9C4))
                        .position(x: x(4, width: width), y: 30)
                } else {
                    let sun = point(sunPosition, width: width)
                    Circle().fill(Color(hex: 0xF7C65A).opacity(0.3)).frame(width: 34, height: 34)
                        .position(sun)
                    Circle().fill(sky == .sunset ? Color(hex: 0xF06B3C) : Color(hex: 0xF2B23C))
                        .frame(width: 22, height: 22)
                        .position(sun)
                }
            }
            // Positions are worked out for each direction below, so draw without mirroring.
            .environment(\.layoutDirection, .leftToRight)
        }
        .accessibilityHidden(true)
    }

    /// The sun's little sky: narrow enough to stay clear of the longest Hijri date, as tall as the header's
    /// lines under the streak. Its path is low at either end and highest at its middle.
    static let width: CGFloat = 130
    static let height: CGFloat = 58

    private func x(_ position: Double, width: CGFloat) -> CGFloat {
        let inset: CGFloat = 17
        let along = inset + CGFloat(position) * (width - inset * 2) / 4
        return direction == .rightToLeft ? width - along : along
    }

    private func point(_ position: Double, width: CGFloat) -> CGPoint {
        let rise = sin(min(max(position, 0), 4) / 4 * .pi) * 28
        return CGPoint(x: x(position, width: width), y: 44 - rise)
    }
}
