import Foundation
import Testing
@testable import GameCore

struct Example: Decodable { let layout: String, seed: UInt32, faces: [Int], shuffled: [Int], moves: [Game.Move], left: Int }
struct Daily: Decodable { let layout: String, seed: UInt32, day: Int }

@Test func sameLayoutsAsTheWebApp() throws {
    let layouts = try decoded("layouts", as: [String: [[Int]]].self)
    #expect(Set(layouts.keys) == Set(Layout.all.map(\.id)))
    for layout in Layout.all { #expect(layout.places.map { [$0.x, $0.y, $0.z] } == layouts[layout.id]) }
    for daily in try decoded("days", as: [Daily].self) { #expect(Game.daily(daily.day) == (daily.layout, daily.seed)) }
}

@Test func sameBoardsAsTheWebApp() throws {
    for example in try decoded("games", as: [Example].self) {
        var game = try Game(layout: example.layout, seed: example.seed)
        #expect(game.faces == example.faces)
        game.shuffle()
        #expect(game.faces == example.shuffled)
        let played = try Game(layout: example.layout, seed: example.seed, moves: example.moves)
        #expect(played.left == example.left && played.moves == example.moves)
    }
}

@Test func onlyFreeMatchingTilesAreTaken() throws {
    var game = try Game(layout: "turtle", seed: 5)
    let pairs = game.pairs(), (a, b) = pairs[0]
    #expect(pairs.count == game.pairCount)
    for (x, y) in [(a, a), (a, 999), (-1, b)] {
        let taken = game.remove(x, y)
        #expect(!taken)
    }
    let covered = try #require(game.layout.above.firstIndex { !$0.isEmpty })
    #expect(!game.isFree(covered))
    let first = game.remove(a, b), again = game.remove(a, b)
    #expect(first && !again && game.left == 142)
    game.undo()
    #expect(game.left == 144)
    #expect(throws: Failure.self) { try Game(layout: "nothing", seed: 1) }
}
