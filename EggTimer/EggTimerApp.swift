import AppKit
import SwiftUI

@main
struct EggTimerApp: App {
    /// Used only by Settings to preview tones; each timer window has its own player.
    private let previewPlayer = AlarmPlayer()
    private let colors = TimerColorRegistry()
    @AppStorage("floatOnTop") private var floatOnTop = false

    var body: some Scene {
        WindowGroup("Egg Timer", id: "timer", for: TimerWindowID.self) { $windowID in
            TimerWindow(windowID: windowID, registry: colors)
        } defaultValue: {
            TimerWindowID(colorIndex: colors.nextColor())
        }
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .newItem) {
                NewTimerButton(colors: colors)
            }
            CommandGroup(after: .windowArrangement) {
                Toggle("Always on Top", isOn: $floatOnTop)
                    .keyboardShortcut("t", modifiers: [.command, .option])
            }
        }

        Settings {
            SettingsView(player: previewPlayer)
        }
    }
}

/// File > New Timer: opens another timer window in the next free color,
/// up to one per color.
private struct NewTimerButton: View {
    let colors: TimerColorRegistry
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("New Timer") {
            guard !colors.isFull else { return }
            openWindow(id: "timer", value: TimerWindowID(colorIndex: colors.nextColor()))
        }
        .keyboardShortcut("n")
        .disabled(colors.isFull)
    }
}
