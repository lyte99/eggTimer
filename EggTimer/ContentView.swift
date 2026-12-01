import SwiftUI

struct ContentView: View {
    let model: TimerModel
    /// This window's color, so several timers can be told apart.
    let color: Color
    /// Optional description shown at the top, e.g. "Pasta".
    @Binding var note: String
    @AppStorage("floatOnTop") private var floatOnTop = false
    @State private var isEditingNote = false
    @FocusState private var noteFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            noteField
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
            display
                .overlay(alignment: .topTrailing) {
                    Toggle(isOn: $floatOnTop) {
                        Image(systemName: floatOnTop ? "pin.fill" : "pin")
                            .foregroundStyle(floatOnTop ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    }
                    .toggleStyle(.button)
                    .buttonStyle(.borderless)
                    .help(floatOnTop ? "Always on top: on (⌥⌘T)" : "Always on top: off (⌥⌘T)")
                    .accessibilityLabel("Always on Top")
                    .padding(8)
                }
                .padding(20)
                // This timer's color fills the band around the time, darkened a
                // bit so white digits stay readable.
                .background(color.mix(with: .black, by: 0.25), ignoresSafeAreaEdges: .horizontal)
            HStack(spacing: 10) {
                Button("M", action: model.pressMinute)
                    .keyboardShortcut(shortcut("m"))
                    .buttonRepeatBehavior(.enabled)
                    .disabled(model.isRunning)
                    .help("Add a minute (M)")
                Button("S", action: model.pressSecond)
                    .keyboardShortcut(shortcut("s"))
                    .buttonRepeatBehavior(.enabled)
                    .disabled(model.isRunning)
                    .help("Add a second (S)")
                Button("Clear", action: model.pressClear)
                    .keyboardShortcut(shortcut(.escape))
                    .disabled(model.isRunning)
                    .help("Reset to 00:00 (Esc)")
                Spacer(minLength: 12)
                Button(model.isRunning ? "Stop" : "Start", action: model.pressStartStop)
                    .keyboardShortcut(shortcut(.space))
                    .buttonStyle(.borderedProminent)
                    .help("Start / stop (Space)")
            }
            .controlSize(.large)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .frame(width: 320)
        .background(WindowLevelSetter(floating: floatOnTop))
    }

    /// Single-key shortcuts are switched off while typing a description, so
    /// typing "m" or a space goes into the text instead of pressing a button.
    private func shortcut(_ key: KeyEquivalent) -> KeyboardShortcut? {
        isEditingNote ? nil : KeyboardShortcut(key, modifiers: [])
    }

    /// Shows the description; click it to edit, Return or Esc to finish.
    /// It's a plain label until clicked so the window never opens with the
    /// text field focused (which would swallow the M/S/Space shortcuts).
    @ViewBuilder private var noteField: some View {
        Group {
            if isEditingNote {
                TextField("Description", text: $note)
                    .textFieldStyle(.plain)
                    .focused($noteFocused)
                    .onAppear { noteFocused = true }
                    .onSubmit { isEditingNote = false }
                    .onExitCommand { isEditingNote = false }
                    .onChange(of: noteFocused) { _, focused in
                        if !focused { isEditingNote = false }
                    }
            } else {
                Text(note.isEmpty ? "Add a description" : note)
                    .foregroundStyle(note.isEmpty ? AnyShapeStyle(.tertiary) : AnyShapeStyle(.primary))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture { isEditingNote = true }
                    .help("Click to edit the description")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel(note.isEmpty ? "Add a description" : "Description: \(note)")
            }
        }
        .font(.title3.weight(.medium))
        .multilineTextAlignment(.center)
    }

    private var display: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(String(format: "%02d", model.minutesPart))
            Text(":").foregroundStyle(.secondary)
            Text(String(format: "%02d", model.secondsPart))
        }
        .font(.system(size: 72, weight: .medium, design: .rounded).monospacedDigit())
        .opacity(model.phase == .alarming && !model.flashOn ? 0.15 : 1)
        .foregroundStyle(model.phase == .alarming ? AnyShapeStyle(.red) : AnyShapeStyle(.primary))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(model.minutesPart) minutes \(model.secondsPart) seconds")
    }
}
