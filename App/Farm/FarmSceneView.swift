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
    /// Darker at night. Done with the lights, since a brightness filter on the view forces it to be drawn
    /// off screen on every frame.
    var dimmed = false
    /// Shows a still picture of the farm and stops the 3D view, as while the page scrolls.
    var frozen = false
    let onSelect: (DayKey) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var box = SceneBox()
    @State private var dragStart: CGSize = .zero
    @State private var zoomStart: Float?
    @State private var size: CGSize = .zero

    var body: some View {
        FarmStage(box: box, frozen: frozen) { anchor in
            let scene = FarmScene(plots: plots, buildings: buildings)
            scene.select(selected)
            scene.root.orientation = simd_quatf(angle: camera.yaw, axis: [0, 1, 0])
            anchor.addChild(scene.root)
            box.scene = scene
            if !reduceMotion { scene.grow() }

            let lights = Self.lights()
            Self.dim(lights, dimmed)
            for light in lights { anchor.addChild(light) }
            box.lights = lights
            box.dimmed = dimmed

            let lens = PerspectiveCamera()
            lens.camera.fieldOfViewInDegrees = 40
            Self.place(lens, camera: camera)
            anchor.addChild(lens)
            box.lens = lens
        } update: { anchor in
            guard var scene = box.scene else { return }
            if scene.signature != FarmScene.signature(plots, buildings) {
                let before = scene.artNames
                scene.root.removeFromParent()
                scene = FarmScene(plots: plots, buildings: buildings)
                anchor.addChild(scene.root)
                box.scene = scene
                let grew = Set(scene.artNames.filter { before[$0.key] != $0.value }.keys)
                if !reduceMotion && !grew.isEmpty { scene.grow(only: grew, from: 0.55) }
            }
            scene.select(selected)
            scene.isolate(focus, duration: reduceMotion ? 0 : Self.flight)
            if box.dimmed != dimmed {
                Self.dim(box.lights, dimmed)
                box.dimmed = dimmed
            }
            scene.root.orientation = simd_quatf(angle: camera.yaw, axis: [0, 1, 0])
            if let lens = box.lens { placeLens(lens, in: scene) }
        }
        .contentShape(.rect)
        .gesture(
            SpatialTapGesture()
                .onEnded { value in
                    if let entity = box.view?.entity(at: value.location), let day = FarmScene.day(of: entity) {
                        onSelect(day)
                    }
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
    static func lights() -> [DirectionalLight] {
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

    /// The key and fill intensities from `lights()`, and how much of them is left at night.
    private static let intensities: [Float] = [2600, 900]
    private static let nightLevel: Float = 0.62

    static func dim(_ lights: [DirectionalLight], _ dimmed: Bool) {
        for (light, intensity) in zip(lights, intensities) {
            light.light.intensity = dimmed ? intensity * nightLevel : intensity
        }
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
                target: plot.position(relativeTo: nil) + [0, 1.5, 0], zoom: Self.focusZoom, pitch: camera.pitch)
        } else if fitsFarm, size.height > topInset + 20 {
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

    /// The whole farm in the view below `topInset`, centred there, at any turn. The farm's footprint is taken
    /// as a circle so the distance doesn't change while it turns, and the zoom scales the result. Its rim is
    /// projected through the lens, so the near edge, which perspective makes larger, is allowed for.
    private func fitting(_ scene: FarmScene) -> Transform {
        let bounds = scene.bounds
        let radius = simd_length(SIMD2(bounds.extents.x, bounds.extents.z)) / 2
        let centre = scene.root.orientation.act(bounds.center)
        let pitch = camera.pitch
        let tanV = tan(Float(20 * Double.pi / 180))
        let tanH = tanV * Float(size.width / size.height)
        // The part of the view below the inset, in the lens's -1...1 units, less a margin.
        let regionTop = 1 - 2 * Float(topInset / size.height)
        let regionSpan = (regionTop + 1) * 0.88
        let forward = -SIMD3<Float>(0, sin(pitch), cos(pitch))
        let up = SIMD3<Float>(0, cos(pitch), -sin(pitch))
        let rim = (0..<24).flatMap { step -> [SIMD3<Float>] in
            let angle = Float(step) / 24 * 2 * .pi
            let around = centre + SIMD3(cos(angle) * radius, 0, sin(angle) * radius)
            return [
                around + [0, bounds.min.y - bounds.center.y, 0],
                around + [0, bounds.max.y - bounds.center.y, 0],
            ]
        }
        func spread(_ distance: Float) -> (low: Float, high: Float, wide: Float) {
            let eye = centre - forward * distance
            var low = Float.infinity
            var high = -Float.infinity
            var wide: Float = 0
            for point in rim {
                let offset = point - eye
                let depth = max(simd_dot(offset, forward), 0.01)
                let y = simd_dot(offset, up) / depth / tanV
                low = min(low, y)
                high = max(high, y)
                wide = max(wide, abs(offset.x / depth / tanH))
            }
            return (low, high, wide)
        }
        // The nearest distance at which the farm fits the region's height and the view's width.
        var near = radius
        var far = radius * 40
        for _ in 0..<24 {
            let middle = (near + far) / 2
            let (low, high, wide) = spread(middle)
            if high - low <= regionSpan && wide <= 0.94 { far = middle } else { near = middle }
        }
        // Never nearer or farther than a sensible range around the old fixed view, whatever the inputs.
        let distance = min(max(far, 9), 30) / (camera.zoom / Self.homeZoom)
        // Slide the aim so the farm's middle sits in the region's middle.
        let (low, high, _) = spread(distance)
        let shift = min(max(((low + high) / 2 - (regionTop - 1) / 2) * distance * tanV, -3), 3)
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
    var lights: [DirectionalLight] = []
    var dimmed = false
    /// The 3D view, for finding the plot under a tap.
    var view: ARView?
}

/// The 3D view, with a still picture of itself to show while `frozen`.
///
/// RealityKit does its work on the main thread on every frame, even when nothing in the farm moves. While the
/// page scrolls, that left scrolling too little of each frame, and it stuttered. So while frozen the view is
/// taken out of the window, which stops RealityKit, and a picture of its last frame stands in its place.
/// The scene stays in the view, so it carries on where it was when the page stops.
private struct FarmStage: UIViewRepresentable {
    let box: SceneBox
    let frozen: Bool
    let make: (AnchorEntity) -> Void
    let update: (AnchorEntity) -> Void

    func makeUIView(context: Context) -> StageView {
        let view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        view.environment.background = .color(.clear)
        view.backgroundColor = .clear
        view.renderOptions.insert(.disableMotionBlur)
        let anchor = AnchorEntity(world: .zero)
        view.scene.addAnchor(anchor)
        box.view = view
        make(anchor)
        return StageView(arView: view, anchor: anchor)
    }

    func updateUIView(_ stage: StageView, context: Context) {
        update(stage.anchor)
        if frozen { stage.freeze() } else { stage.thaw() }
    }
}

/// Holds the 3D view and the picture that stands in for it.
final class StageView: UIView {
    let arView: ARView
    let anchor: AnchorEntity
    private let still = UIImageView()
    private var wantsFrozen = false

    init(arView: ARView, anchor: AnchorEntity) {
        self.arView = arView
        self.anchor = anchor
        super.init(frame: .zero)
        backgroundColor = .clear
        // The stage itself takes the touches, so SwiftUI's gestures on the farm get them; a view that doesn't
        // let SwiftUI's touches fall through to whatever is behind, and the farm stopped responding.
        arView.isUserInteractionEnabled = false
        for view in [arView, still] as [UIView] {
            view.frame = bounds
            view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            addSubview(view)
        }
        still.isHidden = true
        still.isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// Takes a picture of the current frame, shows it, then stops the 3D view. If the picture comes back
    /// without a see-through sky, the 3D view stays, so the farm never shows on a blank box.
    func freeze() {
        guard !wantsFrozen else { return }
        wantsFrozen = true
        guard arView.superview != nil, bounds.width > 0 else { return }
        arView.snapshot(saveToHDR: false) { [weak self] image in
            guard let self, self.wantsFrozen, let image, Self.isSeeThrough(image) else { return }
            self.still.image = image
            self.still.isHidden = false
            self.arView.removeFromSuperview()
        }
    }

    /// Puts the 3D view back under the picture, and removes the picture once RealityKit has drawn again.
    func thaw() {
        guard wantsFrozen else { return }
        wantsFrozen = false
        guard arView.superview == nil else { return }
        arView.frame = bounds
        insertSubview(arView, belowSubview: still)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(120))
            guard let self, !self.wantsFrozen else { return }
            self.still.isHidden = true
            self.still.image = nil
        }
    }

    /// True when the picture's top corner is clear, so the sky behind shows through it as it does the 3D view.
    private static func isSeeThrough(_ image: UIImage) -> Bool {
        guard let cgImage = image.cgImage else { return false }
        switch cgImage.alphaInfo {
        case .none, .noneSkipFirst, .noneSkipLast: return false
        default: break
        }
        var pixel: [UInt8] = [255, 255, 255, 255]
        let drawn = pixel.withUnsafeMutableBytes { bytes -> Bool in
            guard let context = CGContext(
                data: bytes.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.clear(CGRect(x: 0, y: 0, width: 1, height: 1))
            // Draw so the image's top-left pixel lands on the single pixel.
            let height = CGFloat(cgImage.height)
            context.draw(cgImage, in: CGRect(x: 0, y: 1 - height, width: CGFloat(cgImage.width), height: height))
            return true
        }
        return drawn && pixel[3] < 16
    }
}
