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
    let onSelect: (DayKey) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var box = SceneBox()
    @State private var dragStart: CGSize = .zero
    @State private var zoomStart: Float?

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            let scene = FarmScene(plots: plots, buildings: buildings)
            scene.select(selected)
            scene.root.orientation = simd_quatf(angle: camera.yaw, axis: [0, 1, 0])
            content.add(scene.root)
            box.scene = scene
            if !reduceMotion { scene.grow() }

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
                scene = FarmScene(plots: plots, buildings: buildings)
                content.add(scene.root)
                box.scene = scene
                let grew = Set(scene.artNames.filter { before[$0.key] != $0.value }.keys)
                if !reduceMotion && !grew.isEmpty { scene.grow(only: grew, from: 0.55) }
            }
            scene.select(selected)
            scene.isolate(focus, duration: reduceMotion ? 0 : Self.flight)
            scene.root.orientation = simd_quatf(angle: camera.yaw, axis: [0, 1, 0])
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
    static let focusZoom: Float = 2.6
    static let flight: TimeInterval = 0.7

    /// Places the camera, flying it smoothly when the focus changes. While a flight runs, other updates leave
    /// the camera alone so it doesn't jump.
    private func placeLens(_ lens: PerspectiveCamera, in scene: FarmScene) {
        var target: SIMD3<Float> = [0, 0, -0.4]
        var zoom = camera.zoom
        if let focus, let plot = scene.plotEntities[focus] {
            // Aim well above the plot, so the plot sits low in the frame and a full-grown palm fits under the
            // header and the day card.
            target = plot.position(relativeTo: nil) + [0, 1.3, 0]
            zoom = Self.focusZoom
        }
        let transform = Self.transform(target: target, zoom: zoom, pitch: camera.pitch)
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

    /// The camera looks at `target` from a distance set by the zoom and a height set by the tilt.
    static func transform(target: SIMD3<Float>, zoom: Float, pitch: Float) -> Transform {
        let distance = 16.5 / zoom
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
