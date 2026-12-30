import SwiftUI

@main
struct GlintwakeApp: App {
    @StateObject private var game = GameStore()
    @State private var appearance = Appearance()
    var body: some Scene {
        WindowGroup {
            ContentView(game: game)
                .environment(appearance)
                .preferredColorScheme(appearance.palette.scheme)
                .tint(appearance.palette.accent)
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
    @Environment(Appearance.self) private var appearance
    var highlighted = false

    func makeBody(configuration: Configuration) -> some View {
        let palette = appearance.palette
        configuration.label
            .foregroundStyle(highlighted ? palette.background : palette.primary)
            .padding(.horizontal, 15).padding(.vertical, 13)
            .background(highlighted ? palette.accent : palette.panel, in: RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}
