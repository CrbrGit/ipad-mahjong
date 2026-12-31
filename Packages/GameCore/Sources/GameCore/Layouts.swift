/// How the tiles are stacked. The same as in the web app, `site/js/layouts.js`.
public struct Layout: Identifiable, Sendable {
    /// In half tiles; `z` is the layer.
    public struct Place: Hashable, Sendable { public let x: Int, y: Int, z: Int }

    public let id: String
    /// From the lowest and uppermost.
    public let places: [Place]
    /// For each place those above it, and those directly beside it.
    let above: [[Int]], left: [[Int]], right: [[Int]]

    fileprivate init(id: String, blocks: [Block]) {
        self.id = id
        var places: [Place] = []
        for block in blocks {
            let left = Int(2 * block.x), top = Int(2 * block.y)
            for row in 0..<block.height { for column in 0..<block.width { places.append(Place(x: left + 2 * column, y: top + 2 * row, z: block.z)) } }
        }
        places.sort { (a: Place, b: Place) -> Bool in (a.z, a.y, a.x) < (b.z, b.y, b.x) }
        let all = places
        self.places = all
        func near(_ test: (Place, Place) -> Bool) -> [[Int]] {
            all.map { (a: Place) -> [Int] in all.indices.filter { (i: Int) -> Bool in abs(a.y - all[i].y) < 2 && test(a, all[i]) } }
        }
        above = near { (a: Place, b: Place) -> Bool in b.z > a.z && abs(a.x - b.x) < 2 }
        left = near { (a: Place, b: Place) -> Bool in b.z == a.z && b.x == a.x - 2 }
        right = near { (a: Place, b: Place) -> Bool in b.z == a.z && b.x == a.x + 2 }
    }

    public static let all: [Layout] = [
        Layout(id: "pebble", blocks: [
            b(0, 0, 0, 6, 5), b(1, 1, 1, 4, 3), b(2, 1.5, 2, 2, 1),
        ]),
        Layout(id: "garden", blocks: [
            b(0, 0, 0, 8, 6), b(1, 1.5, 1, 6, 3), b(2.5, 2, 2, 3, 2),
        ]),
        Layout(id: "cross", blocks: [
            b(4, 0, 0, 4, 8), b(0, 2, 0, 4, 4), b(8, 2, 0, 4, 4), b(5, 1, 1, 2, 6), b(2, 3, 1, 3, 2), b(7, 3, 1, 3, 2),
            b(5, 2, 2, 2, 4),
        ]),
        Layout(id: "butterfly", blocks: [
            b(1, 0, 0, 3, 1), b(0, 1, 0, 4, 1), b(0, 2, 0, 5, 1), b(1, 3, 0, 4, 1), b(0, 4, 0, 5, 1), b(0, 5, 0, 4, 1),
            b(1, 6, 0, 3, 1), b(7, 0, 0, 3, 1), b(7, 1, 0, 4, 1), b(6, 2, 0, 5, 1), b(6, 3, 0, 4, 1), b(6, 4, 0, 5, 1),
            b(7, 5, 0, 4, 1), b(7, 6, 0, 3, 1), b(5, 0.5, 0, 1, 6), b(5, 1.5, 1, 1, 4), b(1, 1, 1, 3, 2), b(2, 3, 1, 2, 1),
            b(1, 4, 1, 3, 2), b(7, 1, 1, 3, 2), b(7, 3, 1, 2, 1), b(7, 4, 1, 3, 2), b(1.5, 1.5, 2, 2, 1), b(1.5, 4.5, 2, 2, 1),
            b(7.5, 1.5, 2, 2, 1), b(7.5, 4.5, 2, 2, 1),
        ]),
        Layout(id: "diamond", blocks: [
            b(4, 0, 0, 2, 1), b(3, 1, 0, 4, 1), b(2, 2, 0, 6, 1), b(1, 3, 0, 8, 1), b(0, 4, 0, 10, 1), b(1, 5, 0, 8, 1),
            b(2, 6, 0, 6, 1), b(3, 7, 0, 4, 1), b(4, 8, 0, 2, 1), b(4, 1, 1, 2, 1), b(3, 2, 1, 4, 1), b(2, 3, 1, 6, 1),
            b(1, 4, 1, 8, 1), b(2, 5, 1, 6, 1), b(3, 6, 1, 4, 1), b(4, 7, 1, 2, 1), b(4, 2, 2, 2, 1), b(3, 3, 2, 4, 1),
            b(2, 4, 2, 6, 1), b(3, 5, 2, 4, 1), b(4, 6, 2, 2, 1), b(4, 3, 3, 2, 1), b(3, 4, 3, 4, 1), b(4, 5, 3, 2, 1),
            b(4, 4, 4, 2, 1),
        ]),
        Layout(id: "fortress", blocks: [
            b(0, 0, 0, 12, 2), b(0, 2, 0, 2, 4), b(10, 2, 0, 2, 4), b(0, 6, 0, 12, 2), b(4, 3, 0, 4, 2), b(4, 3, 1, 4, 2),
            b(5, 3, 2, 2, 2), b(0, 0, 1, 2, 2), b(10, 0, 1, 2, 2), b(0, 6, 1, 2, 2), b(10, 6, 1, 2, 2), b(0, 0, 2, 2, 2),
            b(10, 0, 2, 2, 2), b(0, 6, 2, 2, 2), b(10, 6, 2, 2, 2),
        ]),
        Layout(id: "pyramid", blocks: [
            b(0, 0, 0, 10, 8), b(1, 1, 1, 8, 6), b(3, 2.5, 2, 4, 3), b(4, 3, 3, 2, 2),
        ]),
        Layout(id: "turtle", blocks: [
            b(1, 0, 0, 12, 1), b(3, 1, 0, 8, 1), b(2, 2, 0, 10, 1), b(1, 3, 0, 12, 2), b(2, 5, 0, 10, 1), b(3, 6, 0, 8, 1),
            b(1, 7, 0, 12, 1), b(0, 3.5, 0, 1, 1), b(13, 3.5, 0, 2, 1), b(4, 1, 1, 6, 6), b(5, 2, 2, 4, 4), b(6, 3, 3, 2, 2),
            b(6.5, 3.5, 4, 1, 1),
        ]),
    ]
    public static func named(_ id: String) -> Layout? { all.first { $0.id == id } }
}

/// A block of tiles; halves put a tile between others.
private struct Block { let x: Double, y: Double, z: Int, width: Int, height: Int }
private func b(_ x: Double, _ y: Double, _ z: Int, _ width: Int, _ height: Int) -> Block { Block(x: x, y: y, z: z, width: width, height: height) }
