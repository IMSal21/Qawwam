import FalahCore
import RealityKit
import UIKit
import WidgetKit

/// Saves the 3D farm as a picture in the App Group, so the farm widgets can show it: widgets can't draw 3D.
/// The app saves a new picture whenever the farm changes.
@MainActor
enum FarmPictureSaver {
    /// The size of the picture in points; it is saved at the screen's scale.
    static let size = CGSize(width: 360, height: 250)

    /// Renders the farm as seen from the farm screen's starting camera. Nil if RealityKit gives no picture.
    static func render(plots: [Plot], buildings: [Building]) async -> UIImage? {
        guard let window = UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first
        else { return nil }

        let view = ARView(frame: CGRect(origin: .zero, size: size), cameraMode: .nonAR, automaticallyConfigureSession: false)
        view.environment.background = .color(UIColor(hex: 0xE3ECE8))
        view.renderOptions.insert(.disableMotionBlur)
        // ARView only draws while it is in a window; keep it out of sight behind everything.
        view.alpha = 0.011
        view.isUserInteractionEnabled = false
        window.insertSubview(view, at: 0)
        defer { view.removeFromSuperview() }

        let anchor = AnchorEntity(world: .zero)
        let scene = FarmScene(plots: plots, buildings: buildings)
        let camera = FarmCamera(yaw: -0.62, pitch: 0.62, zoom: 1.12)
        scene.root.orientation = simd_quatf(angle: camera.yaw, axis: [0, 1, 0])
        anchor.addChild(scene.root)
        for light in FarmSceneView.lights() { anchor.addChild(light) }
        let lens = PerspectiveCamera()
        lens.camera.fieldOfViewInDegrees = 40
        FarmSceneView.place(lens, camera: camera)
        anchor.addChild(lens)
        view.scene.addAnchor(anchor)

        // A few frames for the models and shadows to settle.
        try? await Task.sleep(for: .milliseconds(600))
        return await withCheckedContinuation { continuation in
            view.snapshot(saveToHDR: false) { image in continuation.resume(returning: image) }
        }
    }

    /// Renders the farm and saves it where the widgets read it, then redraws the farm widgets.
    static func save(plots: [Plot], buildings: [Building]) async {
        guard let image = await render(plots: plots, buildings: buildings), let data = image.pngData(),
            let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SharedStorage.appGroup)
        else { return }
        try? data.write(to: folder.appendingPathComponent(SharedStorage.farmPictureFileName), options: .atomic)
        WidgetCenter.shared.reloadTimelines(ofKind: "farm")
    }
}
