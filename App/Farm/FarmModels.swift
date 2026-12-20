import FalahCore
import Foundation
import RealityKit
import UIKit

/// The farm's 3D art: one low-poly model per art name, plus the plot tiles and the island.
///
/// The models are drawn in code by `tools/farm-art` and saved as `.fam` files in `App/Farm/Art`. Each file is
/// a list of flat-coloured triangles grouped by colour. They load once and are shared by every plot.
@MainActor
enum FarmModels {
    /// Height of a plot's berm, where the outlines lie.
    static let tileTop: Float = 0.09
    /// Height of a plot's soil, where palms stand.
    static let soilTop: Float = 0.055

    /// True when `name` has its own model. Unknown names fall back to bare soil (an empty entity).
    static func isKnown(_ name: String) -> Bool {
        FarmArt.allNames.contains(name)
    }

    /// The model for an art name from `world`, standing on the plot or the ground at the origin. Soil names
    /// give an empty entity, because the plot's tile is the soil.
    static func entity(for name: String) -> Entity {
        let root = Entity()
        root.name = name
        guard name.hasPrefix("palm") || name.hasPrefix("building"), let model = model(named: name) else {
            return root
        }
        if name.hasPrefix("palm") { model.position.y = soilTop }
        root.addChild(model)
        return root
    }

    /// The tile for a plot in `state`: planted soil with a berm, a gold berm for a fruiting palm (all five on
    /// time), dry cracked soil, or pale unused sand.
    static func tile(for state: PlotState) -> ModelEntity? {
        switch state {
        case .unused: model(named: "tile.unused")
        case .wilted: model(named: "tile.dry")
        case .fruiting: model(named: "tile.fruit") ?? model(named: "tile.soil")
        default: model(named: "tile.soil")
        }
    }

    /// The island for a month that takes `rows` rows of plots.
    static func ground(rows: Int) -> ModelEntity? {
        model(named: rows <= 5 ? "ground.rows5" : "ground.rows6")
    }

    /// A fresh copy of the named model, or nil when the app has no such file.
    static func model(named name: String) -> ModelEntity? {
        if let cached = cache[name] { return cached?.clone(recursive: true) }
        let loaded = load(name)
        cache[name] = loaded
        return loaded?.clone(recursive: true)
    }

    private static var cache: [String: ModelEntity?] = [:]

    private static func load(_ name: String) -> ModelEntity? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "fam"),
            let data = try? Data(contentsOf: url),
            let groups = FamFile.groups(in: data), !groups.isEmpty
        else { return nil }
        var descriptors: [MeshDescriptor] = []
        var materials: [any Material] = []
        for (index, group) in groups.enumerated() {
            // Each triangle is drawn from both sides with its own flat normal, so the art stays faceted
            // and thin leaves show from below too.
            var positions: [SIMD3<Float>] = []
            var normals: [SIMD3<Float>] = []
            positions.reserveCapacity(group.positions.count * 2)
            normals.reserveCapacity(group.positions.count * 2)
            var start = 0
            while start + 2 < group.positions.count {
                let a = group.positions[start], b = group.positions[start + 1], c = group.positions[start + 2]
                let normal = simd_normalize(simd_cross(b - a, c - a))
                positions += [a, b, c, a, c, b]
                normals += [normal, normal, normal, -normal, -normal, -normal]
                start += 3
            }
            var descriptor = MeshDescriptor(name: "\(name)-\(index)")
            descriptor.positions = MeshBuffers.Positions(positions)
            descriptor.normals = MeshBuffers.Normals(normals)
            descriptor.primitives = .triangles((0..<UInt32(positions.count)).map { $0 })
            descriptor.materials = .allFaces(UInt32(index))
            descriptors.append(descriptor)
            let color = UIColor(red: CGFloat(group.color.x), green: CGFloat(group.color.y),
                                blue: CGFloat(group.color.z), alpha: 1)
            materials.append(SimpleMaterial(color: color, roughness: .float(group.roughness), isMetallic: false))
        }
        guard let mesh = try? MeshResource.generate(from: descriptors) else { return nil }
        let entity = ModelEntity(mesh: mesh, materials: materials)
        entity.name = "model"
        return entity
    }

    // MARK: Simple shapes, for outlines

    static func material(_ color: UIColor) -> SimpleMaterial {
        SimpleMaterial(color: color, roughness: 0.9, isMetallic: false)
    }

    static func box(_ size: SIMD3<Float>, _ color: UIColor, at position: SIMD3<Float>) -> ModelEntity {
        let entity = ModelEntity(mesh: .generateBox(size: size), materials: [material(color)])
        entity.position = position
        return entity
    }
}

/// Reads the `.fam` model format written by `tools/farm-art/mesh.py`. All numbers are little-endian:
/// the magic "FAM1", a UInt32 group count, then for each group the colour as three Float32 (0 to 1),
/// the roughness as a Float32, a UInt32 vertex count and that many Float32 x, y, z positions.
enum FamFile {
    struct Group: Equatable {
        var color: SIMD3<Float>
        var roughness: Float
        var positions: [SIMD3<Float>]
    }

    static func groups(in data: Data) -> [Group]? {
        data.withUnsafeBytes { raw -> [Group]? in
            var offset = 0
            func uint32() -> UInt32? {
                guard offset + 4 <= raw.count else { return nil }
                defer { offset += 4 }
                return UInt32(littleEndian: raw.loadUnaligned(fromByteOffset: offset, as: UInt32.self))
            }
            func float() -> Float? { uint32().map { Float(bitPattern: $0) } }

            guard raw.count >= 8, Array(raw[0..<4]) == Array("FAM1".utf8) else { return nil }
            offset = 4
            guard let count = uint32(), count < 1000 else { return nil }
            var groups: [Group] = []
            for _ in 0..<count {
                guard let r = float(), let g = float(), let b = float(), let roughness = float(),
                    let vertices = uint32(), Int(vertices) * 12 <= raw.count - offset
                else { return nil }
                var positions: [SIMD3<Float>] = []
                positions.reserveCapacity(Int(vertices))
                for _ in 0..<vertices {
                    guard let x = float(), let y = float(), let z = float() else { return nil }
                    positions.append([x, y, z])
                }
                groups.append(Group(color: [r, g, b], roughness: roughness, positions: positions))
            }
            return groups
        }
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
