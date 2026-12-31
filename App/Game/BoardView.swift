import GameCore
import SwiftUI

@Observable
final class BoardState {
    fileprivate(set) var chosen: Int?
    fileprivate(set) var hinted: [Int] = []
    fileprivate(set) var refused: Int?
    fileprivate(set) var refusals = 0
    fileprivate var isStuck = false
    /// The last tiles lie on each other, so shuffling cannot help.
    fileprivate var isHopeless = false

    func undone(_ session: Session) {
        chosen = nil
        check(session)
    }

    func tap(_ i: Int, _ session: Session) {
        guard !session.isOver else { return }
        guard session.game.isFree(i) else { (refused, refusals) = (i, refusals + 1); return }
        guard let first = chosen, first != i, session.game.matches(first, i) else { chosen = chosen == i ? nil : i; return }
        animate(.easeOut(duration: 0.4)) {
            chosen = nil
            hinted = []
            _ = session.game.remove(first, i)
        }
        Sounds.play(.snap)
        session.changed()
        Task {
            try? await Task.sleep(for: .seconds(0.5))
            if session.game.isWon {
                session.complete("You cleared all \(session.game.there.count) tiles.", figures: [(session.game.there.count.formatted(), "Tiles"), (session.game.hints.formatted(), "Hints")])
            } else { check(session) }
        }
    }
    /// Offers help when no pair is left.
    func check(_ session: Session) { if !session.isOver, !session.game.isWon, session.game.pairCount == 0 { isStuck = true } }

    func shuffle(_ session: Session) {
        guard !session.isOver else { return }
        chosen = nil
        let done = animate(.easeInOut(duration: 0.4)) { session.game.shuffle() }
        if done { session.changed() } else { isHopeless = true }
    }
    /// To the last position with a choice.
    fileprivate func back(_ session: Session) {
        animate(.easeOut(duration: 0.4)) { repeat { if !session.game.undo() { break } } while session.game.pairCount < 2 && session.game.canUndo }
        session.changed()
    }
    func hint(_ session: Session) {
        guard !session.isOver else { return }
        guard let (a, b) = session.game.pairs().first else { return check(session) }
        session.game.hints += 1
        session.changed()
        hinted = [a, b]
        Task {
            try? await Task.sleep(for: .seconds(2.6))
            if hinted == [a, b] { hinted = [] }
        }
    }
}

struct BoardButtons: View {
    let session: Session
    var body: some View {
        Group {
            BarButton(title: "Shuffle", symbol: "shuffle", id: "shuffle") { session.board.shuffle(session) }
            BarButton(title: "Hint", symbol: "lightbulb", id: "hint") { session.board.hint(session) }
        }
        .disabled(session.isOver)
    }
}

/// Size and position of all tiles so that a layout fills its space.
struct Arrangement {
    let width: Double, height: Double, depth: Double, corners: [CGPoint]

    init(_ layout: Layout, in size: CGSize, most: Double = 110) {
        let places = layout.places, columns = Double(places.map(\.x).max() ?? 0) / 2 + 1, rows = Double(places.map(\.y).max() ?? 0) / 2 + 1, layers = Double(places.map(\.z).max() ?? 0)
        let ratio = 4.0 / 3, shift = 0.1
        let w = max(1, min(most, size.width / (columns + shift * (layers + 1)), size.height / ((rows + shift * (layers + 1)) * ratio))), h = w * ratio, d = w * shift
        let left = (size.width - columns * w + (layers - 1) * d) / 2, top = (size.height - rows * h + (layers - 1) * d) / 2
        (width, height, depth) = (w, h, d)
        corners = places.map { CGPoint(x: left + Double($0.x) / 2 * w - Double($0.z) * d, y: top + Double($0.y) / 2 * h - Double($0.z) * d) }
    }
}

struct BoardView: View {
    let session: Session
    @AppStorage("dimBlocked") private var dimsBlocked = false

    var body: some View {
        GeometryReader { space in
            let inner = CGSize(width: space.size.width - 20, height: space.size.height - 12), places = Arrangement(session.game.layout, in: inner)
            ZStack(alignment: .topLeading) {
                ForEach(session.game.there.indices, id: \.self) { i in
                    if session.game.there[i] { tile(i, places) }
                }
            }
            .frame(width: inner.width, height: inner.height, alignment: .topLeading)
            .padding(.leading, 10).padding(.top, 2)
        }
        .onAppear { session.board.check(session) }
        .alert("No more pairs", isPresented: Binding { session.board.isStuck } set: { session.board.isStuck = $0 }) {
            Button("Undo") { session.board.back(session) }
            Button("Shuffle") { session.board.shuffle(session) }
        } message: { Text("Shuffle the tiles that are left, or take back your last moves.") }
        .alert("No more pairs", isPresented: Binding { session.board.isHopeless } set: { session.board.isHopeless = $0 }) {
            Button("Undo") { session.board.back(session) }
        } message: { Text("Neither can shuffling help: the last tiles lie on each other.") }
    }

    private func tile(_ i: Int, _ places: Arrangement) -> some View {
        let board = session.board, isFree = session.game.isFree(i)
        return TileView(face: session.game.faces[i], width: places.width, height: places.height, depth: places.depth, look: board.chosen == i ? .chosen : board.hinted.contains(i) ? .hinted : .plain)
            .brightness(dimsBlocked && !isFree ? -0.32 : 0)
            .modifier(Shake(trigger: board.refused == i ? board.refusals : 0))
            .contentShape(.rect)
            .onTapGesture { board.tap(i, session) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(FaceName.of(session.game.faces[i]))
            .accessibilityAddTraits(board.chosen == i ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { board.tap(i, session) }
            .accessibilityIdentifier("tile-\(i)")
            .accessibilityHidden(!isFree)
            .offset(x: places.corners[i].x, y: places.corners[i].y)
            // Around its own middle: the tile was only shifted to its place.
            .transition(.scale(scale: 1.25, anchor: UnitPoint(x: places.corners[i].x / places.width + 0.5, y: places.corners[i].y / places.height + 0.5)).combined(with: .opacity))
            .zIndex(Double(i))
    }
}

struct TileView: View {
    enum Look { case plain, chosen, hinted }
    let face: Int
    let width: Double, height: Double, depth: Double
    let look: Look

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: width * 0.11)
        Image("tile-\(face)").resizable().scaledToFit().padding(width * 0.04)
            .frame(width: width - 1, height: height - 1)
            .background {
                ZStack {
                    shape.fill(.black.opacity(0.22)).offset(x: depth * 1.6, y: depth * 2)
                    shape.fill(Color(hex: 0x8D6F3A)).offset(x: depth, y: depth)
                    shape.fill(Color(hex: 0xD9C793)).offset(x: depth * 0.6, y: depth * 0.6)
                    shape.fill(Color(hex: 0xEADFC0)).offset(x: depth * 0.3, y: depth * 0.3)
                    shape.fill(look == .plain ? Color(hex: 0xFFFCF0) : Color(hex: 0xFFE27A)).strokeBorder(look == .plain ? Color(hex: 0xD8C9A4) : Color(hex: 0xFF9500), lineWidth: look == .plain ? 1 : width * 0.06)
                }
            }
            .phaseAnimator([1, 1.07], trigger: look == .hinted) { $0.scaleEffect(look == .hinted ? $1 : 1) } animation: { _ in .easeInOut(duration: 0.3) }
    }
}

struct Shake: ViewModifier {
    let trigger: Int
    func body(content: Content) -> some View {
        content.phaseAnimator([0, -5, 5, 0], trigger: trigger) { $0.offset(x: $1) } animation: { _ in .linear(duration: 0.07) }
    }
}

/// A small picture of a layout.
struct Miniature: View {
    let layout: Layout

    var body: some View {
        Canvas { context, size in
            let places = Arrangement(layout, in: CGSize(width: size.width - 12, height: size.height - 12), most: 22)
            for (place, corner) in zip(layout.places, places.corners) {
                let frame = CGRect(x: corner.x + 6, y: corner.y + 6, width: places.width - 0.7, height: places.height - 0.7)
                context.fill(Path(roundedRect: frame.offsetBy(dx: places.depth, dy: places.depth), cornerRadius: 1.5), with: .color(Color(hex: 0x8D6F3A)))
                context.fill(Path(roundedRect: frame, cornerRadius: 1.5), with: .color(Color(hue: 0.125, saturation: 0.33 - Double(place.z) * 0.07, brightness: 0.86 + Double(place.z) * 0.035)))
            }
        }
        .accessibilityHidden(true)
    }
}
