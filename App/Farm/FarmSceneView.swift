import FalahCore
import RealityKit
import SwiftUI
import UIKit

/// How the farm is being looked at: turned by `yaw`, tilted by `pitch`, and zoomed.
struct FarmCamera: Equatable {
    var yaw: Float = -0.62
    var pitch: Float = 0.6
    var zoom: Float = 1

    static let pitchRange: ClosedRange<Float> = 0.32...1.15
    static let zoomRange: ClosedRange<Float> = 0.6...2.6

    mutating func turn(by angle: Float) { yaw += angle }
    mutating func tilt(by angle: Float) { pitch = min(max(pitch + angle, Self.pitchRange.lowerBound), Self.pitchRange.upperBound) }
    mutating func zoom(by factor: Float) { zoom = min(max(zoom * factor, Self.zoomRange.lowerBound), Self.zoomRange.upperBound) }
}

/// The 3D farm. Drag to turn and tilt, pinch to zoom, tap a plot to select its day.
/// With `turnOnly`, as on the main screen, only a sideways drag turns it, so an up-and-down drag still scrolls.
struct FarmSceneView: View {
    let plots: [Plot]
    let buildings: [Building]
    let selected: DayKey
    @Binding var camera: FarmCamera
    var turnOnly = false
    /// A day to fly the camera to, close up on its palm. Nil flies back to the whole farm.
    var focus: DayKey? = nil
    /// Frames the whole farm, however many rows it has, in the view below `topInset` points, instead of
    /// looking from a fixed distance. The zoom then scales that framing, 1 being the whole farm.
    var fitsFarm = false
    var topInset: CGFloat = 0
    /// How much of the view's bottom the farm stays out of, where cards overlap it. Anything that strays there
    /// is tucked under the cards instead of cut off flat at the view's edge.
    var bottomInset: CGFloat = 0
    let onSelect: (DayKey) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var box = SceneBox()
    @State private var dragStart: CGSize = .zero
    @State private var zoomStart: Float?
    @State private var size: CGSize = .zero

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            let scene = FarmScene(plots: plots, buildings: buildings, marksToday: fitsFarm)
            scene.select(selected)
            scene.root.orientation = simd_quatf(angle: camera.yaw, axis: [0, 1, 0])
            content.add(scene.root)
            box.scene = scene
            if !reduceMotion {
                scene.grow()
                scene.bobPin()
            }

            for light in Self.lights() { content.add(light) }

            let lens = PerspectiveCamera()
            lens.camera.fieldOfViewInDegrees = 40
            Self.place(lens, camera: camera)
            content.add(lens)
            box.lens = lens
        } update: { content in
            guard var scene = box.scene else { return }
            if scene.signature != FarmScene.signature(plots, buildings) {
                let before = scene.artNames
                content.remove(scene.root)
                scene = FarmScene(plots: plots, buildings: buildings, marksToday: fitsFarm)
                content.add(scene.root)
                box.scene = scene
                if !reduceMotion { scene.bobPin() }
                let grew = Set(scene.artNames.filter { before[$0.key] != $0.value }.keys)
                if !reduceMotion && !grew.isEmpty { scene.grow(only: grew, from: 0.55) }
            }
            scene.select(selected)
            scene.isolate(focus, duration: reduceMotion ? 0 : Self.flight)
            scene.root.orientation = simd_quatf(angle: camera.yaw, axis: [0, 1, 0])
            scene.facePin(yaw: camera.yaw)
            if let lens = box.lens { placeLens(lens, in: scene) }
        }
        .gesture(
            SpatialTapGesture()
                .targetedToAnyEntity()
                .onEnded { value in
                    if let day = FarmScene.day(of: value.entity) { onSelect(day) }
                }
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: turnOnly ? 12 : 6)
                .onChanged { value in
                    if turnOnly && abs(value.translation.width) < abs(value.translation.height) { return }
                    let dx = Float(value.translation.width - dragStart.width)
                    let dy = Float(value.translation.height - dragStart.height)
                    camera.turn(by: dx * 0.011)
                    if !turnOnly { camera.tilt(by: dy * 0.006) }
                    dragStart = value.translation
                }
                .onEnded { _ in dragStart = .zero }
        )
        .simultaneousGesture(
            MagnifyGesture()
                .onChanged { value in
                    let start = zoomStart ?? camera.zoom
                    zoomStart = start
                    camera.zoom = min(max(start * Float(value.magnification), FarmCamera.zoomRange.lowerBound),
                                      FarmCamera.zoomRange.upperBound)
                }
                .onEnded { _ in zoomStart = nil }
        )
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
    }

    /// A warm key light with soft shadows, which give the farm its depth, and a cool fill.
    static func lights() -> [Entity] {
        let key = DirectionalLight()
        key.light.intensity = 2600
        key.light.color = UIColor(hex: 0xFFF4E0)
        key.shadow = DirectionalLightComponent.Shadow(maximumDistance: 40, depthBias: 2)
        key.look(at: .zero, from: [-4.5, 8, 4], relativeTo: nil)
        let fill = DirectionalLight()
        fill.light.intensity = 900
        fill.look(at: .zero, from: [5, 4, -3], relativeTo: nil)
        return [key, fill]
    }

    /// How close the camera comes to a focused palm, as a zoom. The main screen makes the farm taller while a
    /// palm is open, so at this zoom a full-grown palm and its plot fill the space under the day card.
    static let focusZoom: Float = 3.1
    static let flight: TimeInterval = 0.7

    /// Places the camera, flying it smoothly when the focus changes. While a flight runs, other updates leave
    /// the camera alone so it doesn't jump.
    private func placeLens(_ lens: PerspectiveCamera, in scene: FarmScene) {
        let transform: Transform
        if let focus, let plot = scene.plotEntities[focus] {
            // Aim well above the plot, so the plot sits low in the frame and a full-grown palm fits under the
            // header and the day card.
            transform = Self.transform(
                target: plot.position(relativeTo: nil) + [0, 1.28, 0], zoom: Self.focusZoom, pitch: camera.pitch)
        } else if fitsFarm, size.height > topInset + bottomInset + 20 {
            transform = fitting(scene)
        } else {
            transform = Self.transform(target: [0, 0, -0.4], zoom: camera.zoom, pitch: camera.pitch)
        }
        if focus != box.focused {
            box.focused = focus
            if reduceMotion {
                lens.transform = transform
            } else {
                lens.move(to: transform, relativeTo: nil, duration: Self.flight, timingFunction: .easeInOut)
                box.flyingUntil = Date().addingTimeInterval(Self.flight)
            }
            return
        }
        if Date() < box.flyingUntil { return }
        lens.transform = transform
    }

    /// The whole farm in the view below `topInset`, centred there, at any turn. The farm's outline is turned
    /// as the farm is and projected through the lens, so the near edge, which perspective makes larger, is
    /// allowed for, and the farm fills the space whichever way it faces. The zoom scales the result.
    private func fitting(_ scene: FarmScene) -> Transform {
        let points = scene.outline.map { scene.root.orientation.act($0) }
        let centre = points.reduce(.zero, +) / Float(points.count)
        let pitch = camera.pitch
        let tanV = tan(Float(20 * Double.pi / 180))
        let tanH = tanV * Float(size.width / size.height)
        // The part of the view between the insets, in the lens's -1...1 units, less a small margin.
        let regionTop = 1 - 2 * Float(topInset / size.height)
        let regionBottom = -1 + 2 * Float(bottomInset / size.height)
        let forward = -SIMD3<Float>(0, sin(pitch), cos(pitch))
        let up = SIMD3<Float>(0, cos(pitch), -sin(pitch))
        let right = SIMD3<Float>(1, 0, 0)
        // Seen from `distance` behind a target slid `shift` up from the centre, a point `along` up, `deep` ahead
        // and `across` from the centre lands at (along - shift) / (deep + distance) / tanV on the lens's height,
        // and its width doesn't depend on the slide. So for each distance, the slides that keep every point
        // inside the region form a range, and the farm fits when that range isn't empty. This is exact, so the
        // farm fills the region with no band left over.
        let margin = (regionTop - regionBottom) * 0.0075
        let top = regionTop - margin
        let bottom = regionBottom + margin
        let parts = points.map { point -> (along: Float, deep: Float, across: Float) in
            let offset = point - centre
            return (simd_dot(offset, up), simd_dot(offset, forward), abs(simd_dot(offset, right)))
        }
        func slides(_ distance: Float) -> ClosedRange<Float>? {
            var lowest = -Float.infinity
            var highest = Float.infinity
            for part in parts {
                let depth = max(part.deep + distance, 0.01)
                if part.across / depth / tanH > 0.96 { return nil }
                lowest = max(lowest, part.along - top * tanV * depth)
                highest = min(highest, part.along - bottom * tanV * depth)
            }
            return lowest <= highest ? lowest...highest : nil
        }
        // The nearest distance at which the farm fits the region's height and the view's width.
        var near: Float = 2
        var far: Float = 80
        for _ in 0..<28 {
            let middle = (near + far) / 2
            if slides(middle) != nil { far = middle } else { near = middle }
        }
        let distance = far / (camera.zoom / Self.homeZoom)
        // Centre the farm in the region: the middle of the slides that fit, or, zoomed in, of where it would.
        let range = slides(far) ?? 0...0
        let shift = (range.lowerBound + range.upperBound) / 2
        return Self.transform(target: centre + up * shift, distance: distance, pitch: pitch)
    }

    /// The main screen's starting zoom, which `fitsFarm` treats as "the whole farm".
    static let homeZoom: Float = 1.12

    /// The camera looks at `target` from a distance set by the zoom and a height set by the tilt.
    static func transform(target: SIMD3<Float>, zoom: Float, pitch: Float) -> Transform {
        transform(target: target, distance: 16.5 / zoom, pitch: pitch)
    }

    static func transform(target: SIMD3<Float>, distance: Float, pitch: Float) -> Transform {
        let eye = target + [0, sin(pitch) * distance, cos(pitch) * distance]
        let lens = Entity()
        lens.look(at: target, from: eye, relativeTo: nil)
        return lens.transform
    }

    /// The camera looks at the middle of the farm from a distance set by the zoom and a height set by the tilt.
    static func place(_ lens: PerspectiveCamera, camera: FarmCamera) {
        lens.transform = transform(target: [0, 0, -0.4], zoom: camera.zoom, pitch: camera.pitch)
    }
}

/// Keeps the scene and camera between updates.
@MainActor
final class SceneBox {
    var scene: FarmScene?
    var lens: PerspectiveCamera?
    /// The day the camera is on, and when its flight there ends.
    var focused: DayKey?
    var flyingUntil = Date.distantPast
}
