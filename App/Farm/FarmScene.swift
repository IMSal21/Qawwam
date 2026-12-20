import FalahCore
import RealityKit
import UIKit

/// Builds the 3D farm from the plots and buildings worked out in FalahCore. It decides only where things
/// stand and how the tiles are coloured; what grows on each plot comes from its art name.
@MainActor
final class FarmScene {
    /// Everything that turns and zooms together.
    let root = Entity()
    /// One entity per day, named `plot-<day>`, that taps can find.
    private(set) var plotEntities: [DayKey: Entity] = [:]
    /// The art name each day shows, so a rebuild can tell which palms grew.
    private(set) var artNames: [DayKey: String] = [:]
    private var selection: Entity?
    private var selectedDay: DayKey?
    /// The day shown on its own, with the rest of the farm faded away. Nil shows the whole farm.
    private var isolatedDay: DayKey?
    /// What the scene was built from, so it is rebuilt only when that changes.
    let signature: String
    /// The points that outline the whole farm before it is turned: the island's top and underside, and a box
    /// over the plots and buildings as tall as a full-grown palm. They come from the island's known size, not
    /// from measuring the models, so the framing is the same on every device and before anything has grown.
    let outline: [SIMD3<Float>]
    /// The gold pin over today's palm, so it stands out at a glance on the main screen.
    private(set) var todayPin: Entity?

    static let spacing: Float = 1.08
    static let tileSize: Float = 0.96

    init(plots: [Plot], buildings: [Building], marksToday: Bool = false) {
        signature = Self.signature(plots, buildings)
        let rows = (plots.map(\.position.row).max() ?? 4) + 1
        if let ground = FarmModels.ground(rows: rows) { root.addChild(ground) }
        var outline = Self.outline(rows: rows) + buildings.flatMap(Self.outline(of:))

        for plot in plots {
            let entity = Self.plotEntity(plot)
            root.addChild(entity)
            plotEntities[plot.day] = entity
            artNames[plot.day] = plot.artName
        }

        for building in buildings {
            let entity = FarmModels.entity(for: building.artName)
            entity.position = Self.place(of: building)
            root.addChild(entity)
        }

        if marksToday, let today = plots.first(where: \.isToday), let plot = plotEntities[today.day] {
            let pin = Self.pin()
            pin.position = plot.position + [0, Self.palmTop(today.artName) + 0.12, 0]
            root.addChild(pin)
            todayPin = pin
            outline.append(pin.position + [0, Self.pinTop, 0])
        }
        self.outline = outline
    }

    /// Moves the bright gold outline to `day`.
    func select(_ day: DayKey) {
        guard day != selectedDay else { return }
        selectedDay = day
        selection?.removeFromParent()
        guard let plot = plotEntities[day] else { return }
        let frame = Self.frame(color: UIColor(hex: 0xF2C766), width: 0.07)
        frame.position.y = 0.005
        plot.addChild(frame)
        selection = frame
    }

    /// Fades out everything but `day`'s palm and its plot, so the camera's close-up shows them alone; nil
    /// brings the whole farm back.
    func isolate(_ day: DayKey?, duration: TimeInterval) {
        guard day != isolatedDay else { return }
        isolatedDay = day
        let kept = day.flatMap { plotEntities[$0] }
        for entity in root.children {
            fade(entity, to: kept == nil || entity === kept ? 1 : 0, duration: duration)
        }
    }

    private func fade(_ entity: Entity, to opacity: Float, duration: TimeInterval) {
        let from = entity.components[OpacityComponent.self]?.opacity ?? 1
        // The end value goes on the component, so it holds once the animation ends.
        entity.components.set(OpacityComponent(opacity: opacity))
        if opacity > 0 { entity.isEnabled = true }
        let fade = FromToByAnimation<Float>(
            from: from, to: opacity, duration: duration, timing: .easeInOut, bindTarget: .opacity)
        if duration > 0, from != opacity, let animation = try? AnimationResource.generate(with: fade) {
            entity.playAnimation(animation)
        }
        guard opacity == 0 else { return }
        // Once gone, switch it off too, so it casts no shadow and can't be tapped.
        let day = isolatedDay
        Task { @MainActor [weak self, weak entity] in
            try? await Task.sleep(for: .seconds(duration))
            if let self, self.isolatedDay == day { entity?.isEnabled = false }
        }
    }

    /// How tall the palm in `artName` stands, from the tile, so the pin points at its top, whatever its stage.
    /// The heights are the tops of the models `tools/farm-art` draws.
    static func palmTop(_ artName: String) -> Float {
        let heights: [Character: Float] = ["1": 0.18, "2": 0.28, "3": 0.34, "4": 0.71, "5": 1.27]
        guard artName.hasPrefix("palm.stage"), let stage = artName.dropFirst("palm.stage".count).first,
            let height = heights[stage]
        else { return FarmModels.soilTop }
        return FarmModels.soilTop + height
    }

    /// A gold map pin, pointing down at today's palm, drawn unlit so it reads in any light. Its tip is at its
    /// origin. It is about a plot tall, so it shows at a glance however far the camera is.
    private static func pin() -> Entity {
        let pin = Entity()
        pin.name = "today-pin"
        let gold = UnlitMaterial(color: UIColor(hex: 0xF2B632))
        let point = ModelEntity(mesh: .generateCone(height: pinPoint, radius: 0.3), materials: [gold])
        point.orientation = simd_quatf(angle: .pi, axis: [1, 0, 0])
        point.position.y = pinPoint / 2
        let head = ModelEntity(mesh: .generateSphere(radius: pinHead), materials: [gold])
        head.position.y = pinPoint + pinHead * 0.55
        let dot = ModelEntity(mesh: .generateSphere(radius: 0.17), materials: [UnlitMaterial(color: .white)])
        dot.position = [0, head.position.y, pinHead * 0.72]
        let face = Entity()
        face.name = "face"
        face.addChild(point)
        face.addChild(head)
        face.addChild(dot)
        pin.addChild(face)
        return pin
    }

    static let pinPoint: Float = 0.6
    static let pinHead: Float = 0.4
    /// From the pin's tip to the top of its head, at the top of its bob.
    static let pinTop: Float = pinPoint + pinHead * 1.55 + 0.16

    /// Bobs the pin gently up and down, forever. Not called with Reduce Motion.
    func bobPin() {
        guard let pin = todayPin else { return }
        var up = pin.transform
        up.translation.y += 0.16
        let bob = FromToByAnimation<Transform>(
            from: pin.transform, to: up, duration: 0.9, timing: .easeInOut, bindTarget: .transform,
            repeatMode: .autoReverse)
        if let animation = try? AnimationResource.generate(with: bob) { pin.playAnimation(animation) }
    }

    /// Keeps the pin's dot facing the camera as the farm turns, so it always reads as a pin.
    func facePin(yaw: Float) {
        todayPin?.findEntity(named: "face")?.orientation = simd_quatf(angle: -yaw, axis: [0, 1, 0])
    }

    /// Grows the palms in: all of them one after another on opening, or only those in `days`.
    func grow(only days: Set<DayKey>? = nil, from start: Float = 0.01) {
        let order = plotEntities.keys.sorted()
        for (index, day) in order.enumerated() where days?.contains(day) ?? true {
            guard let art = plotEntities[day]?.findEntity(named: "art"), !art.children.isEmpty else { continue }
            art.scale = SIMD3(repeating: start)
            let delay = days == nil ? 150 + index * 28 : 0
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(delay))
                var grown = art.transform
                grown.scale = .one
                art.move(to: grown, relativeTo: art.parent, duration: 0.52, timingFunction: .easeOut)
            }
        }
    }

    /// The day of the plot that `entity` belongs to.
    static func day(of entity: Entity) -> DayKey? {
        var current: Entity? = entity
        while let node = current {
            if node.name.hasPrefix("plot-") { return DayKey(String(node.name.dropFirst("plot-".count))) }
            current = node.parent
        }
        return nil
    }

    static func signature(_ plots: [Plot], _ buildings: [Building]) -> String {
        plots.map { "\($0.day)|\($0.artName)|\($0.state)|\($0.isToday);" }.joined()
            + buildings.map(\.rawValue).joined(separator: ",")
    }

    // MARK: Layout

    /// The farm's outline for `rows` rows of plots, matching the island `tools/farm-art` draws for them: each
    /// band of its stepped side, as far out as it reaches, then the palms' and the buildings' tops.
    static func outline(rows: Int) -> [SIMD3<Float>] {
        let front = z(row: rows - 1) + 1.1
        let back: Float = -4.55
        func corners(inset: Float, y: Float, x: Float = 4.3, near: Float? = nil, far: Float? = nil)
            -> [SIMD3<Float>]
        {
            let x = x - inset
            let near = (near ?? front) - inset
            let far = (far ?? back) + inset
            return [[-x, y, far], [x, y, far], [-x, y, near], [x, y, near]]
        }
        // Each band is a rectangle with rounded corners, as `rounded_rect` draws it; following the corners' curve
        // rather than their square tips lets the camera come a little closer.
        func band(inset: Float, y: Float) -> [SIMD3<Float>] {
            let x0 = -4.3 + inset, x1 = 4.3 - inset, z0 = back + inset, z1 = front - inset
            let radius = max(0.02, 0.6 - inset)
            let centres: [(Float, Float, Float)] = [
                (x1 - radius, z1 - radius, 0), (x0 + radius, z1 - radius, 90), (x0 + radius, z0 + radius, 180),
                (x1 - radius, z0 + radius, 270),
            ]
            return centres.flatMap { cx, cz, start in
                (0...4).map { step -> SIMD3<Float> in
                    let angle = (start + Float(step) * 22.5) * .pi / 180
                    return [cx + cos(angle) * radius, y, cz + sin(angle) * radius]
                }
            }
        }
        let bands: [(y: Float, inset: Float)] = [
            (0, -0.05), (-0.32, 0), (-0.36, 0.05), (-0.6, 0.12), (-0.66, 0.2), (-0.95, 0.55), (-1.15, 1.25),
        ]
        return bands.flatMap { band(inset: $0.inset, y: $0.y) }
            // Full-grown palms over the plots.
            + corners(inset: 0, y: 1.35, x: 3.8, near: z(row: rows - 1) + 0.5, far: -2.2)
    }

    /// A box round `building` as tall as its art, so only the buildings the farm has can make it smaller.
    static func outline(of building: Building) -> [SIMD3<Float>] {
        let height: Float =
            switch building {
            case .well: 0.98
            case .farmhouse: 1.4
            case .courtyard: 0.64
            case .gate: 1.15
            case .mosque: 1.98
            }
        let middle = place(of: building)
        return [[-0.65, height, -0.65], [0.65, height, -0.65], [-0.65, height, 0.65], [0.65, height, 0.65]]
            .map { middle + $0 }
    }

    /// Sunday on the right, as the mockup reads in Arabic.
    static func x(column: Int) -> Float { Float(3 - column) * spacing }
    static func z(row: Int) -> Float { Float(row - 2) * spacing + 0.5 }

    /// Where each building stands: along the back of the island, and the gate on the left edge.
    /// `tools/farm-art` keeps the island's shrubs and stones clear of these spots.
    static func place(of building: Building) -> SIMD3<Float> {
        switch building {
        case .well: [-3.35, 0, -3.4]
        case .farmhouse: [0.95, 0, -3.5]
        case .courtyard: [-1.55, 0, -3.45]
        case .gate: [-3.98, 0, 0.4]
        case .mosque: [3.15, 0, -3.45]
        }
    }

    private static func plotEntity(_ plot: Plot) -> Entity {
        let entity = Entity()
        entity.name = "plot-\(plot.day.description)"
        entity.position = [x(column: plot.position.column), 0, z(row: plot.position.row)]

        let tile = Entity()
        tile.name = "tile"
        if let model = FarmModels.tile(for: plot.state) { tile.addChild(model) }
        tile.components.set(CollisionComponent(shapes: [.generateBox(size: [tileSize, 0.6, tileSize])]))
        tile.components.set(InputTargetComponent())
        entity.addChild(tile)

        // A fruiting plot's whole berm is gold (its tile); today gets a bold green outline.
        if plot.isToday {
            entity.addChild(frame(color: UIColor(hex: 0x23845A), width: 0.08, height: 0.02))
        }

        let art = FarmModels.entity(for: plot.artName)
        art.name = "art"
        entity.addChild(art)
        return entity
    }

    /// A thin square outline lying on top of a tile.
    private static func frame(color: UIColor, width: Float, height: Float = 0.012) -> Entity {
        let frame = Entity()
        let half = tileSize / 2 - width / 2
        let y = FarmModels.tileTop + height / 2
        frame.addChild(FarmModels.box([tileSize, height, width], color, at: [0, y, half]))
        frame.addChild(FarmModels.box([tileSize, height, width], color, at: [0, y, -half]))
        frame.addChild(FarmModels.box([width, height, tileSize], color, at: [half, y, 0]))
        frame.addChild(FarmModels.box([width, height, tileSize], color, at: [-half, y, 0]))
        return frame
    }
}
