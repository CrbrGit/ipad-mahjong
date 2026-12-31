import GameCore
import SwiftUI

struct PlayPage: View {
    @Environment(Store.self) private var store
    @Environment(Navigator.self) private var navigator

    private func state(_ game: Game) -> Text { Text("\(String(localized: "Continue")) · \(game.progress.percent)") }

    var body: some View {
        let day = Day.number(), board = Game.daily(day), saved = store.games["daily"], daily = saved?.day == day ? saved : nil, isDone = store.results.contains { $0.day == day && $0.won }
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let layout = Layout.named(board.layout) {
                    DailyCard(title: "Board of the Day", subtitle: layout.name, state: isDone ? Text("Cleared") : daily.map(state) ?? Text("Play"), isDone: isDone) {
                        if let daily { navigator.open(daily) } else { navigator.begin(try? Game(day: day, layout: board.layout, seed: board.seed)) }
                    } picture: { Miniature(layout: layout).frame(width: 210, height: 132) }
                }
                Text("Take away two equal tiles. A tile is free when nothing lies on it and its left or right side is open. Any two flowers match, and any two seasons.").font(.subheadline).foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 225), spacing: 20)], spacing: 20) { ForEach(Layout.all) { card($0) } }
            }
            .padding(20)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Mahjong")
    }

    private func card(_ layout: Layout) -> some View {
        let game = store.games[layout.id], best = store.results.filter { $0.won && $0.layout == layout.id }.map(\.seconds).min()
        return Button {
            if let game { navigator.open(game) } else { navigator.begin(GameOptions.fresh(layout.id)) }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Miniature(layout: layout).frame(height: 140).frame(maxWidth: .infinity).background(Color(hex: 0x2B6B4F), in: .rect(cornerRadius: 14))
                    .overlay(alignment: .topTrailing) { if best != nil { Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(.white, .green).padding(8).accessibilityLabel(Text("Cleared")) } }
                    .padding(.bottom, 6)
                Text(layout.name).font(.title3.bold())
                Text("\(layout.places.count) tiles").font(.subheadline).foregroundStyle(.secondary)
                (game.map(state) ?? best.map { Text("Best time: \(TimeText.clock($0))") } ?? Text(verbatim: " ")).font(.subheadline).foregroundStyle(.secondary)
            }
            .padding(14)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("layout-\(layout.id)")
    }
}

struct ResultsPage: View {
    @Environment(Store.self) private var store

    var body: some View {
        let won = store.results.filter(\.won)
        return ResultsLayout(
            figures: [Figure(value: won.count.formatted(), label: "Boards cleared"), Figure(value: TimeText.clock(won.map(\.seconds).min() ?? 0), label: "Best time"), Figure(value: TimeText.spent(store.results.reduce(0) { $0 + $1.seconds }), label: "Time spent")],
            milestones: [Milestone(title: "First board cleared", isReached: !won.isEmpty), Milestone(title: "10 boards cleared", isReached: won.count >= 10), Milestone(title: "100 boards cleared", isReached: won.count >= 100),
                         Milestone(title: "All layouts cleared", isReached: Layout.all.allSatisfy { layout in won.contains { $0.layout == layout.id } }),
                         Milestone(title: "Turtle cleared without a hint", isReached: won.contains { $0.layout == "turtle" && $0.hints + $0.shuffles == 0 }), Milestone(title: "Board of the day cleared", isReached: won.contains { $0.day != nil })],
            head: ["Layout", "Tiles", "Hints", "Time"],
            rows: won.map { .init(id: $0.id, date: $0.finishedAt, cells: [Layout.named($0.layout).map { Text($0.name) } ?? Text(verbatim: ""), Text($0.tiles, format: .number), Text($0.hints, format: .number), Text(verbatim: TimeText.clock($0.seconds))]) })
    }
}
