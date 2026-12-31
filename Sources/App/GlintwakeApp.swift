import SwiftUI

@main
struct GlintwakeApp: App {
    @StateObject private var game = GameStore()
    @State private var appearance = Appearance()
    var body: some Scene {
        WindowGroup {
            ContentView(game: game)
                .modifier(GameColors())
                .environment(appearance)
                #if os(macOS)
                .frame(minWidth: 340, minHeight: 500)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 420, height: 640)
        .windowResizability(.contentMinSize)
        .windowStyle(.hiddenTitleBar)
        #endif
    }
}

struct SoftButton: ButtonStyle {
    @Environment(\.gamePalette) private var palette
    var highlighted = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(highlighted ? palette.background : palette.primary)
            .padding(.horizontal, 15).padding(.vertical, 13)
            .background(highlighted ? palette.accent : palette.panel, in: RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}
