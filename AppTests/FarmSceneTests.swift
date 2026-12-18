import FalahCore
import RealityKit
import XCTest

@testable import Falah

@MainActor
final class FarmSceneTests: XCTestCase {
    func testEveryArtNameHasAShape() {
        for name in FarmArt.allNames {
            XCTAssertTrue(FarmModels.isKnown(name), name)
            let entity = FarmModels.entity(for: name)
            XCTAssertEqual(entity.name, name)
            if name.hasPrefix("palm") || name.hasPrefix("building") {
                XCTAssertFalse(entity.children.isEmpty, "\(name) has no shape")
            }
        }
    }

    func testEveryTileAndGroundHasAModel() {
        for name in ["tile.soil", "tile.fruit", "tile.dry", "tile.unused", "ground.rows5", "ground.rows6"] {
            let model = FarmModels.model(named: name)
            XCTAssertNotNil(model, name)
            XCTAssertFalse(model?.model?.mesh.contents.models.isEmpty ?? true, name)
        }
        XCTAssertNotNil(FarmModels.tile(for: .wilted))
        XCTAssertNotNil(FarmModels.tile(for: .fruiting))
        XCTAssertNotNil(FarmModels.ground(rows: 6))
    }

    func testModelFilesParse() throws {
        var data = Data("FAM1".utf8)
        func append(_ value: UInt32) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        func append(_ value: Float) { append(value.bitPattern) }
        append(UInt32(1))
        for value: Float in [1, 0.5, 0, 0.9] { append(value) }
        append(UInt32(3))
        for value: Float in [0, 0, 0, 1, 0, 0, 0, 1, 0] { append(value) }

        let groups = try XCTUnwrap(FamFile.groups(in: data))

        XCTAssertEqual(groups, [FamFile.Group(color: [1, 0.5, 0], roughness: 0.9, positions: [[0, 0, 0], [1, 0, 0], [0, 1, 0]])])
        XCTAssertNil(FamFile.groups(in: Data("NOPE".utf8)))
        XCTAssertNil(FamFile.groups(in: data.dropLast(4)))
    }

    func testAnUnknownNameIsBareSoil() {
        XCTAssertFalse(FarmModels.isKnown("palm.stage9"))
        XCTAssertTrue(FarmModels.entity(for: "tree.oak").children.isEmpty)
    }

    func testOnePlotPerDayOfTheMonth() throws {
        let (log, days, now) = try Self.month()
        let farm = FarmBuilder.farm(log, days: days, at: now)
        let plots = farm.month(containing: DayKey(days.last!))

        let scene = FarmScene(plots: plots, buildings: farm.buildings)

        XCTAssertEqual(scene.plotEntities.count, plots.count)
        for plot in plots {
            let entity = try XCTUnwrap(scene.plotEntities[plot.day])
            XCTAssertEqual(FarmScene.day(of: entity), plot.day)
            XCTAssertEqual(entity.findEntity(named: "art")?.children.isEmpty, plot.stage == 0)
        }
    }

    func testATapOnATileFindsItsDay() throws {
        let (log, days, now) = try Self.month()
        let farm = FarmBuilder.farm(log, days: days, at: now)
        let plots = farm.month(containing: DayKey(days.last!))
        let scene = FarmScene(plots: plots, buildings: farm.buildings)
        let plot = try XCTUnwrap(plots.first)

        let tile = try XCTUnwrap(scene.plotEntities[plot.day]?.children.first)

        XCTAssertNotNil(tile.components[CollisionComponent.self])
        XCTAssertEqual(FarmScene.day(of: tile), plot.day)
    }

    /// Three days in Riyadh, all five prayed on time, read on the third day at noon.
    private static func month() throws -> (PrayerLog, [PrayerDay], Date) {
        let calculator = PrayerTimesCalculator(settings: .ummAlQura)
        var log = PrayerLog()
        var days: [PrayerDay] = []
        for date in 1...3 {
            let day = try calculator.day(
                DateComponents(year: 2026, month: 11, day: date), at: SaudiCities.riyadh.location, in: TodayStore.saudi)
            days.append(day)
            if date < 3 {
                for prayer in Prayer.allCases {
                    try log.markPrayed(prayer, in: day, at: day.time(of: prayer).addingTimeInterval(300))
                }
            }
        }
        return (log, days, days[2].time(of: .dhuhr).addingTimeInterval(600))
    }
}
