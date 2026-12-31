import Foundation

/// Faces: 0-8 circles, 9-17 bamboo, 18-26 characters, 27-30 winds, 31-33 dragons, 34-37 flowers, 38-41 seasons.
public enum Face {
    /// Tiles of the same group match: equal ones, any two flowers and any two seasons.
    public static func group(_ face: Int) -> Int { face < 34 ? face : face < 38 ? 34 : 35 }
}

/// A game of mahjong solitaire. Stored are only the layout, the deal and the moves; the tiles follow from playing them again.
public struct Game: Sendable, Codable, Identifiable {
    public static let app = "mahjong"
    public enum Move: Equatable, Sendable { case pair(Int, Int), shuffle }

    public var facts: Facts
    /// Only for the board of the day.
    public let day: Int?
    public let layout: Layout, seed: UInt32
    public private(set) var there: [Bool]
    /// The face at each place. Those of removed tiles stay, for undoing.
    public private(set) var faces: [Int], moves: [Move] = []
    private var past: [(there: [Bool], faces: [Int])] = []
    public var undos: Int, hints: Int

    /// The full set of 144 tiles as 72 pairs.
    private static let pairs: [[Int]] = (0..<68).map { [$0 / 2, $0 / 2] } + [[34, 35], [36, 37], [38, 39], [40, 41]]

    public init(facts: Facts? = nil, day: Int? = nil, layout id: String, seed: UInt32, moves: [Move] = [], undos: Int = 0, hints: Int = 0) throws {
        guard let layout = Layout.named(id), undos >= 0, hints >= 0 else { throw Failure.notAGame }
        self.facts = try facts ?? Facts()
        (self.day, self.layout, self.seed, self.undos, self.hints) = (day, layout, seed, undos, hints)
        there = Array(repeating: true, count: layout.places.count)
        var random = SeededRandom(seed: seed)
        let pairs = Array(random.shuffled(Self.pairs).prefix(there.count / 2))
        guard let faces = Self.dealt(layout, there, pairs, &random) else { throw Failure.notAGame }
        self.faces = faces
        for move in moves {
            let done = switch move {
            case .pair(let a, let b): remove(a, b)
            case .shuffle: shuffle()
            }
            guard done else { throw Failure.notAGame }
        }
    }
    /// The same board for everybody on the same day.
    public static func daily(_ day: Int) -> (layout: String, seed: UInt32) {
        var random = SeededRandom(seed: mixed(Day.seed, day))
        return (Layout.all[random.below(Layout.all.count)].id, random.next())
    }

    private static func isFree(_ layout: Layout, _ there: [Bool], _ i: Int) -> Bool {
        !layout.above[i].contains { there[$0] } && (!layout.left[i].contains { there[$0] } || !layout.right[i].contains { there[$0] })
    }
    /// Puts `pairs` on the places that are `there`, by taking tiles away backwards, so that there is a way to win. Nil when chance finds none.
    private static func dealt(_ layout: Layout, _ there: [Bool], _ pairs: [[Int]], _ random: inout SeededRandom) -> [Int]? {
        attempts: for _ in 0..<200 {
            var left = there, faces = Array(repeating: 0, count: there.count)
            for pair in random.shuffled(pairs) {
                let free = left.indices.filter { left[$0] && isFree(layout, left, $0) }
                if free.count < 2 { continue attempts }
                let places = random.shuffled(free)
                for n in 0..<2 {
                    faces[places[n]] = pair[n]
                    left[places[n]] = false
                }
            }
            return faces
        }
        return nil
    }

    public var id: String { facts.id }
    public var slot: String { day == nil ? layout.id : "daily" }
    public var left: Int { there.count { $0 } }
    public var isWon: Bool { left == 0 }
    public var started: Bool { !moves.isEmpty }
    public var canUndo: Bool { !past.isEmpty }
    public var progress: Double { 1 - Double(left) / Double(there.count) }
    public var shuffles: Int { moves.count { $0 == .shuffle } }

    public func isFree(_ i: Int) -> Bool { there.indices.contains(i) && there[i] && Self.isFree(layout, there, i) }
    public func matches(_ a: Int, _ b: Int) -> Bool { a != b && Face.group(faces[a]) == Face.group(faces[b]) }

    /// All pairs that can be taken now, the most helpful first: those that free the most other tiles.
    public func pairs() -> [(Int, Int)] {
        let free = there.indices.filter(isFree)
        var found: [(gain: Int, pair: (Int, Int))] = []
        for (n, a) in free.enumerated() {
            for b in free[(n + 1)...] where matches(a, b) {
                var next = there
                (next[a], next[b]) = (false, false)
                // When all tiles of a kind that are left are free, taking them can do no harm.
                let harmless = there.indices.allSatisfy { !there[$0] || Face.group(faces[$0]) != Face.group(faces[a]) || free.contains($0) }
                found.append((next.indices.count { next[$0] && Self.isFree(layout, next, $0) } + (harmless ? 100 : 0), (a, b)))
            }
        }
        return found.enumerated().sorted { ($1.element.gain, $0.offset) < ($0.element.gain, $1.offset) }.map(\.element.pair)
    }
    public var pairCount: Int {
        let free = there.indices.filter(isFree)
        return free.enumerated().reduce(0) { sum, item in sum + free[(item.offset + 1)...].count { matches(item.element, $0) } }
    }

    @discardableResult public mutating func remove(_ a: Int, _ b: Int) -> Bool {
        guard isFree(a), isFree(b), matches(a, b) else { return false }
        past.append((there, faces))
        (there[a], there[b]) = (false, false)
        moves.append(.pair(a, b))
        return true
    }
    /// Changes the faces of the tiles that are left so that they can be won. False when their places do not allow it.
    @discardableResult public mutating func shuffle() -> Bool {
        if isWon { return false }
        let kept = there.indices.filter { there[$0] }.map { faces[$0] }.sorted()
        let pairs = stride(from: 0, to: kept.count, by: 2).map { [kept[$0], kept[$0 + 1]] }
        var random = SeededRandom(seed: mixed(seed, moves.count + 1))
        guard var next = Self.dealt(layout, there, pairs, &random) else { return false }
        for i in there.indices where !there[i] { next[i] = faces[i] }
        past.append((there, faces))
        faces = next
        moves.append(.shuffle)
        return true
    }
    @discardableResult public mutating func undo() -> Bool {
        guard let last = past.popLast() else { return false }
        (there, faces) = last
        moves.removeLast()
        undos += 1
        return true
    }

    public func outcome(finishedAt: Double = Facts.now()) -> Outcome {
        Outcome(id: id, slot: slot, day: day, won: isWon, layout: layout.id, tiles: there.count, undos: undos, hints: hints, shuffles: shuffles, seconds: facts.seconds, finishedAt: finishedAt)
    }

    // MARK: Storing

    private enum Key: String, CodingKey { case id, day, layout, seed, moves, undos, hints, seconds, updatedAt }
    public init(from decoder: any Decoder) throws {
        let r = try decoder.container(keyedBy: Key.self)
        let facts = try Facts(id: r.decode(String.self, forKey: .id), seconds: r.decode(Double.self, forKey: .seconds), updatedAt: r.decode(Double.self, forKey: .updatedAt))
        try self.init(facts: facts, day: r.decodeIfPresent(Int.self, forKey: .day), layout: r.decode(String.self, forKey: .layout), seed: r.decode(UInt32.self, forKey: .seed),
                      moves: r.decode([Move].self, forKey: .moves), undos: r.decode(Int.self, forKey: .undos), hints: r.decode(Int.self, forKey: .hints))
    }
    public func encode(to encoder: any Encoder) throws {
        var r = encoder.container(keyedBy: Key.self)
        try r.encode(id, forKey: .id)
        try r.encode(day, forKey: .day)
        try r.encode(layout.id, forKey: .layout)
        try r.encode(seed, forKey: .seed)
        try r.encode(moves, forKey: .moves)
        try r.encode(undos, forKey: .undos)
        try r.encode(hints, forKey: .hints)
        try r.encode(facts.seconds, forKey: .seconds)
        try r.encode(facts.updatedAt, forKey: .updatedAt)
    }
}

/// In files a pair of numbers, or "x" for shuffling.
extension Game.Move: Codable {
    public init(from decoder: any Decoder) throws {
        let value = try decoder.singleValueContainer()
        if let text = try? value.decode(String.self), text == "x" { self = .shuffle; return }
        let pair = try value.decode([Int].self)
        guard pair.count == 2 else { throw Failure.notAGame }
        self = .pair(pair[0], pair[1])
    }
    public func encode(to encoder: any Encoder) throws {
        var value = encoder.singleValueContainer()
        switch self {
        case .pair(let a, let b): try value.encode([a, b])
        case .shuffle: try value.encode("x")
        }
    }
}

/// How a game ended.
public struct Outcome: Codable, Identifiable, Equatable, Sendable {
    public var id: String, slot: String, day: Int?, won: Bool, layout: String, tiles: Int, undos: Int, hints: Int, shuffles: Int, seconds: Double, finishedAt: Double
    var isUsable: Bool { Layout.named(layout) != nil && (slot == "daily" || Layout.named(slot) != nil) && [tiles, undos, hints, shuffles].allSatisfy { $0 >= 0 } }

    private enum Key: String, CodingKey { case id, slot, day, won, layout, tiles, undos, hints, shuffles, seconds, finishedAt }
    /// Written out because the web app wants `day` even when it is null.
    public func encode(to encoder: any Encoder) throws {
        var r = encoder.container(keyedBy: Key.self)
        try r.encode(id, forKey: .id)
        try r.encode(slot, forKey: .slot)
        try r.encode(day, forKey: .day)
        try r.encode(won, forKey: .won)
        try r.encode(layout, forKey: .layout)
        try r.encode(tiles, forKey: .tiles)
        try r.encode(undos, forKey: .undos)
        try r.encode(hints, forKey: .hints)
        try r.encode(shuffles, forKey: .shuffles)
        try r.encode(seconds, forKey: .seconds)
        try r.encode(finishedAt, forKey: .finishedAt)
    }
}
