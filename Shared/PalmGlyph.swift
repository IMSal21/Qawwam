import QawwamCore
import SwiftUI

/// A flat drawing of a plot for the widgets, in the 3D farm's colours: soil, then a seed, a sprout and a palm
/// that grows to stage 5, with dates when every prayer was on time and drooping brown fronds when wilted.
/// Widgets can't run the 3D scene, so this stands in for its still renders until the final art.
struct PalmGlyph: View {
    let plot: Plot

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let soil = Path(
                roundedRect: CGRect(x: w * 0.08, y: h * 0.72, width: w * 0.84, height: h * 0.22),
                cornerRadius: h * 0.06)
            let soilColor: Color =
                switch plot.state {
                case .wilted where plot.stage == 0: Color(hex: 0xC9B08A)
                case .future, .unused: Color(hex: 0xDCD3C0)
                default: Color(hex: 0xA97C50)
                }
            context.fill(soil, with: .color(soilColor))
            let wilted = plot.state == .wilted
            let leaf = wilted ? Color(hex: 0xA38A6A) : Color(hex: 0x2F7A52)
            let leafB = wilted ? Color(hex: 0xB39B78) : Color(hex: 0x3D8A5F)
            let base = CGPoint(x: w / 2, y: h * 0.74)
            switch plot.stage {
            case 1:
                context.fill(
                    Path(ellipseIn: CGRect(x: w * 0.4, y: h * 0.64, width: w * 0.2, height: h * 0.12)),
                    with: .color(Color(hex: 0x6B4A2E)))
            case 2:
                var stem = Path()
                stem.move(to: base)
                stem.addLine(to: CGPoint(x: base.x, y: h * 0.52))
                context.stroke(stem, with: .color(leafB), lineWidth: max(w * 0.05, 1))
                frond(&context, from: CGPoint(x: base.x, y: h * 0.52), dx: -w * 0.18, dy: h * 0.02, color: leaf)
                frond(&context, from: CGPoint(x: base.x, y: h * 0.52), dx: w * 0.18, dy: h * 0.02, color: leafB)
            case 3...5:
                let heights: [Int: CGFloat] = [3: 0.3, 4: 0.42, 5: 0.54]
                let height = heights[plot.stage, default: 0.54] * h
                let lean: CGFloat = wilted ? w * 0.08 : 0
                let top = CGPoint(x: base.x + lean, y: base.y - height)
                var trunk = Path()
                trunk.move(to: base)
                trunk.addLine(to: top)
                context.stroke(trunk, with: .color(Color(hex: 0x8C6440)), lineWidth: max(w * 0.07, 1.5))
                let reaches: [Int: CGFloat] = [3: 0.2, 4: 0.27, 5: 0.34]
                let reach = reaches[plot.stage, default: 0.34] * w
                let droop: CGFloat = (wilted ? 0.22 : 0.08) * h
                for (index, dx) in [CGFloat(-1), -0.6, 0.6, 1].enumerated() {
                    let lift = abs(dx) < 1 ? -h * 0.06 : 0
                    let color = index % 2 == 0 ? leaf : leafB
                    frond(&context, from: top, dx: reach * dx, dy: droop + lift, color: color)
                }
                if plot.state == .fruiting {
                    for dx in [CGFloat(-0.09), 0, 0.09] {
                        let dot = CGRect(
                            x: top.x + w * dx - w * 0.055, y: top.y + h * 0.02, width: w * 0.11, height: w * 0.11)
                        context.fill(Path(ellipseIn: dot), with: .color(Theme.dates))
                    }
                }
            default:
                break
            }
        }
        .accessibilityHidden(true)
    }

    private func frond(
        _ context: inout GraphicsContext, from start: CGPoint, dx: CGFloat, dy: CGFloat, color: Color
    ) {
        var path = Path()
        path.move(to: start)
        path.addQuadCurve(
            to: CGPoint(x: start.x + dx, y: start.y + dy),
            control: CGPoint(x: start.x + dx * 0.5, y: start.y - abs(dx) * 0.35))
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
    }
}
