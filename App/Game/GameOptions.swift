import GameCore
import SwiftUI

/// What the shared screens have to know about this game.
enum GameOptions {
    static let defaults: [String: Setting] = ["table": .text("felt"), "dimBlocked": .flag(false)]
    static let toggles = [Option(id: "dimBlocked", title: "Darken Blocked Tiles", detail: "Shows at a glance which tiles can be taken.")]
    static let hasUndo = true
    static let goOn: LocalizedStringResource = "Continue"

    static func fresh(_ layout: String) -> Game? { try? Game(layout: layout, seed: .random(in: 0...(.max))) }
    static func again(_ game: Game) -> Game? { fresh(game.layout.id) }
    static func restart(_ game: Game) -> Game? { try? Game(day: game.day, layout: game.layout.id, seed: game.seed) }
}

extension Session {
    var status: [Pill] { [Pill(id: "left", text: "\(game.left) tiles"), Pill(id: "pairs", text: "\(game.pairCount) pairs possible")] }
}

extension Layout {
    var name: LocalizedStringResource {
        switch id {
        case "pebble": "Pebble"
        case "garden": "Garden"
        case "cross": "Cross"
        case "butterfly": "Butterfly"
        case "diamond": "Diamond"
        case "fortress": "Fortress"
        case "pyramid": "Pyramid"
        default: "Turtle"
        }
    }
}

enum FaceName {
    static func of(_ face: Int) -> Text {
        switch face {
        case ..<9: Text("\(face + 1) of circles")
        case ..<18: Text("\(face - 8) of bamboo")
        case ..<27: Text("\(face - 17) of characters")
        case 27: Text("East wind")
        case 28: Text("South wind")
        case 29: Text("West wind")
        case 30: Text("North wind")
        case 31: Text("Red dragon")
        case 32: Text("Green dragon")
        case 33: Text("White dragon")
        case ..<38: Text("Flower \(face - 33)")
        default: Text("Season \(face - 37)")
        }
    }
}

/// SwiftUI has a type of this name too.
typealias Layout = GameCore.Layout
