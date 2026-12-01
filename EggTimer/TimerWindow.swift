import SwiftUI

/// The colors timer windows are told apart by, in the order they're handed out.
enum TimerColor {
    static let palette: [(name: String, color: Color)] = [
        ("Blue", .blue),
        ("Red", .red),
        ("Green", .green),
        ("Orange", .orange),
        ("Purple", .purple),
        ("Teal", .teal),
        ("Brown", .brown),
        ("Yellow", .yellow),
    ]

    static func name(_ index: Int) -> String { palette[index % palette.count].name }
    static func color(_ index: Int) -> Color { palette[index % palette.count].color }
}

/// Identifies one timer window. The UUID keeps every window distinct even if
/// two share a color; both fields are saved so windows restore with their color.
struct TimerWindowID: Codable, Hashable {
    var id = UUID()
    var colorIndex: Int
}

/// Tracks which colors open windows are using, so a new timer gets one that
/// isn't already on screen. There's one window per color at most.
@MainActor
@Observable
final class TimerColorRegistry {
    private var inUse: [UUID: Int] = [:]

    /// True once every color has a window, so File > New Timer is disabled.
    var isFull: Bool { inUse.count >= TimerColor.palette.count }

    func register(_ window: TimerWindowID) { inUse[window.id] = window.colorIndex % TimerColor.palette.count }
    func unregister(_ window: TimerWindowID) { inUse[window.id] = nil }

    /// The first unused color, or the least-used one once every color is taken.
    func nextColor() -> Int {
        let counts = Dictionary(inUse.values.map { ($0, 1) }, uniquingKeysWith: +)
        return TimerColor.palette.indices.min { counts[$0, default: 0] < counts[$1, default: 0] } ?? 0
    }
}

/// One timer window: owns its own countdown and alarm sound.
struct TimerWindow: View {
    let windowID: TimerWindowID
    let registry: TimerColorRegistry
    /// Saved per window, so it comes back when the app relaunches.
    @SceneStorage("note") private var note = ""

    @State private var model: TimerModel = {
        let player = AlarmPlayer()
        return TimerModel(beep: { player.alarmBeep() }, silence: { player.stop() })
    }()

    var body: some View {
        let colorName = TimerColor.name(windowID.colorIndex)
        ContentView(model: model, color: TimerColor.color(windowID.colorIndex), note: $note)
            // The Window menu lists these titles, so show the description there too.
            .navigationTitle(note.isEmpty ? "Egg Timer – \(colorName)" : "\(note) – \(colorName)")
            .onAppear { registry.register(windowID) }
            .onDisappear {
                registry.unregister(windowID)
                model.shutDown()
            }
    }
}
