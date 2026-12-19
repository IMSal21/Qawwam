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
    /// What the scene was built from, so it is rebuilt only when that changes.
    let signature: String

    static let spacing: Float = 1.08
    static let tileSize: Float = 0.96

    init(plots: [Plot], buildings: [Building]) {
        signature = Self.signature(plots, buildings)
        let rows = (plots.map(\.position.row).max() ?? 4) + 1
        if let ground = FarmModels.ground(rows: rows) { root.addChild(ground) }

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
