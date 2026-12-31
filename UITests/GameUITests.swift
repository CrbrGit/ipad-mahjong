import XCTest

final class GameUITests: Driver {
    func testChoosingHintsAndComingBack() throws {
        let app = try launch()
        sleep(1)
        keep("play")
        tap(find(app, "layout-turtle"))
        wait("the turtle") { self.pill(app, "left") == "144 tiles" }
        sleep(1)
        keep("turtle")
        tap(app, "hint")
        usleep(600_000)
        keep("hint")
        tap(app, "shuffle")
        sleep(1)
        XCTAssertEqual(pill(app, "left"), "144 tiles")
        tap(app, "undo")
        app.terminate()
        app.launchArguments.append("-keeps-data")
        app.launch()
        tap(find(app, "layout-turtle"))
        wait("the turtle again") { self.pill(app, "left") == "144 tiles" }
    }

    func testTheLastPairs() throws {
        let app = try launch("nearly")
        tap(find(app, "layout-garden"))
        wait("the last tiles") { self.pill(app, "left") == "8 tiles" }
        for (a, b) in [(12, 13), (19, 27), (28, 46), (35, 36)] {
            tap(app, "tile-\(a)")
            if a == 12 { XCTAssert(element(app, "tile-12").isSelected); keep("chosen") }
            tap(app, "tile-\(b)")
            usleep(600_000)
        }
        XCTAssert(element(app, "finish-message").waitForExistence(timeout: 15))
        keep("won")
        keepShow("won-show")
        tap(app, "done")
        pages(app, "Results", "Settings", shot: "en")
    }

    func testNoPairsLeft() throws {
        let app = try launch("stuck")
        tap(find(app, "layout-fortress"))
        XCTAssert(app.alerts.firstMatch.waitForExistence(timeout: 15))
        keep("stuck")
        tap(app.alerts.buttons["Undo"])
        wait("tiles are back") { !app.alerts.firstMatch.exists && self.pill(app, "left") != "24 tiles" }
        tap(app, "shuffle")
        sleep(1)
        keep("shuffled")
    }

    func testAllLayoutsInFrench() throws {
        let app = try launch(nil, ["-dimBlocked", "YES"], language: "fr")
        for layout in ["pebble", "garden", "cross", "butterfly", "diamond", "fortress", "pyramid", "turtle"] {
            tap(find(app, "layout-\(layout)"))
            XCTAssert(element(app, "tile-0").waitForExistence(timeout: 10) || element(app, "left").exists)
            sleep(1)
            keep("\(layout)-fr")
            tap(app, "back")
        }
    }

    func testTheBoardOfTheDayUpright() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = try launch()
        sleep(1)
        keep("play-upright")
        tap(app, "daily")
        XCTAssert(element(app, "left").waitForExistence(timeout: 10))
        sleep(1)
        keep("daily-upright")
    }
}
