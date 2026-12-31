import SwiftUI

struct ContentView: View {
    @ObservedObject var game: GameStore
    @ObservedObject private var audio = AudioController.shared
    @Environment(Appearance.self) private var appearance
    @Environment(\.gamePalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var markDrawn = true
    @State private var showPreparing = false
    private var classic: Bool { appearance.style == .classic }
    @Environment(\.scenePhase) private var scenePhase
    @State private var showAudio = false
    @State private var showAppearance = false
    @State private var showDifficulty = false
    @State private var showHelp = false
    @State private var confirmRestart = false

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.height < 600
            // A portrait iPad or a tall Mac window has more room for the board above the controls.
            let sideBySide = geo.size.width > geo.size.height &&
                (geo.size.width >= 640 || (geo.size.height < 480 && geo.size.width >= 520))
            VStack(spacing: compact ? 7 : 12) {
                header
                if sideBySide {
                    HStack(spacing: compact ? 14 : 24) {
                        VStack(spacing: 10) {
                            routeStatus
                            fittedBoard
                        }
                        controls.frame(width: min(330, max(288, geo.size.width * 0.47)))
                    }
                } else {
                    routeStatus
                    fittedBoard
                    controls.frame(maxWidth: 440)
                }
            }
            .padding(compact ? 10 : 16)
            .frame(maxWidth: sideBySide ? 1000 : 852, maxHeight: sideBySide ? 820 : 1200)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                ZStack {
                    palette.background
                    if appearance.theme != .graphite {
                        RadialGradient(colors: [palette.accent.opacity(0.07), .clear], center: .topLeading, startRadius: 0, endRadius: 600)
                    }
                }.ignoresSafeArea()
            }
        }
        .foregroundStyle(palette.primary)
        #if DEBUG
        .modifier(ScreenshotPresentation(showDifficulty: $showDifficulty, showAppearance: $showAppearance))
        #endif
        .disabled(game.isGenerating)
        .overlay { preparationNotice }
        .task(id: game.isGenerating) {
            // A prepared next puzzle is usually available immediately. Avoid a one-frame spinner.
            guard game.isGenerating else { showPreparing = false; return }
            try? await Task.sleep(for: .milliseconds(200))
            if !Task.isCancelled && game.isGenerating { showPreparing = true }
        }
        .onChange(of: game.finished && !game.isAnimating, initial: true) { previous, finished in
            // Only a new finish draws a mark. Restoring a game or resizing the window does not.
            if !finished {
                markDrawn = false
            } else if !previous {
                withAnimation(reduceMotion ? nil : .linear(duration: 0.60)) { markDrawn = true }
            }
        }
        .sheet(isPresented: $showDifficulty) { difficultyPicker }
        .modifier(AppearanceSheet(isPresented: $showAppearance))
        .sheet(isPresented: $showHelp) { help }
        .sheet(isPresented: $showAudio) { audioSettings }
        .onChange(of: scenePhase, initial: true) { _, phase in audio.setActive(phase == .active) }
        .confirmationDialog("Restart.Confirm".localized, isPresented: $confirmRestart, titleVisibility: .visible) {
            Button("Button.Restart".localized, role: .destructive) { game.restart() }
        }
        #if os(macOS)
        .background(keyboardShortcuts)
        #endif
    }

    private var header: some View {
        HStack(spacing: 6) {
            ViewThatFits(in: .horizontal) {
                Text("App.Name".localized.uppercased())
                    .font(.system(size: 13, weight: .bold, design: .monospaced)).tracking(2.4).fixedSize()
                Text("App.Name".localized.uppercased())
                    .font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(1).fixedSize()
                Image(systemName: "sparkle").accessibilityLabel("App.Name".localized)
            }
            .foregroundStyle(palette.accent)
            #if DEBUG
            // A marker on the entire stack replaces each control's identifier in XCTest.
            .modifier(ScreenshotReadiness(sheet: false))
            #endif
            Spacer(minLength: 0)
            Button { showDifficulty = true } label: {
                HStack(spacing: 8) {
                    Text(game.difficulty.titleKey.localized).lineLimit(1).minimumScaleFactor(0.8)
                    Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(palette.accent)
                .padding(.horizontal, 12).frame(height: 44)
                .background(palette.accent.opacity(0.08), in: Capsule())
            }.buttonStyle(.plain).fixedSize().accessibilityIdentifier("difficulty")
            if !classic {
                headerButton(soundIcon, "Audio.Title", id: "audio-settings") { showAudio = true }
            }
            headerButton("paintpalette", "Appearance.Title", id: "appearance") {
                showAppearance = true
            }
            .accessibilityValue("\(appearance.theme.title), \(palette.modeTitle)")
            headerButton("questionmark", "Help.Title", id: "help") { showHelp = true }
        }
    }

    private var soundIcon: String {
        audio.effectsEnabled || audio.ambienceEnabled ? "speaker.wave.2" : "speaker.slash"
    }

    private func headerButton(_ icon: String, _ key: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 16, weight: .medium))
                .frame(width: 44, height: 44).background(palette.panel, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain).accessibilityLabel(key.localized)
        .accessibilityIdentifier(id).help(key.localized)
    }

    /// The board receives only the space left after the controls have been measured.
    /// There is no scroll container on the play screen to compete with board swipes.
    private var fittedBoard: some View {
        GeometryReader { geometry in
            let side = max(1, min(geometry.size.width, geometry.size.height))
            BoardView(game: game)
                .frame(width: side, height: side)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder private var routeStatus: some View {
        if classic { classicStatus } else { RouteProgress(game: game) }
    }

    private var classicStatus: some View {
        HStack(spacing: 6) {
            Text("Game.Limit".localized(game.level.par))
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            stat("diamond.fill", "\(game.position.collected)/\(game.level.gems.count)", color: palette.gold)
                .accessibilityIdentifier("crystals")
            stat("arrow.triangle.turn.up.right.diamond", "\(game.moves)/\(game.level.par)", color: game.outcome == .exhausted ? palette.coral : palette.secondary)
                .accessibilityIdentifier("moves")
        }.frame(height: 24)
    }

    private let controlSpacing: CGFloat = 6
    private let guidanceHeight: CGFloat = 30

    private var messageTransition: AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 5))
    }

    private func panelTransition(result: Bool) -> AnyTransition {
        guard !reduceMotion else { return .opacity }
        // Dim the outgoing labels before new ones cross them. No delay on game actions.
        let fade = AnyTransition.opacity.combined(with: .scale(scale: result ? 0.96 : 0.98))
        let entrance = result ? fade.combined(with: .offset(y: 9)) : fade
        return .asymmetric(insertion: entrance.animation(.smooth(duration: result ? 0.27 : 0.18).delay(0.06)),
                           removal: fade.animation(.easeOut(duration: 0.12)))
    }

    private var preparationNotice: some View {
        ZStack {
            if showPreparing {
                HStack(spacing: 12) {
                    ProgressView().controlSize(.small).tint(palette.accent)
                    Text("Game.Generating".localized)
                        .font(.system(size: 14, weight: .medium)).foregroundStyle(palette.primary)
                }
                .padding(18)
                .background(palette.panel, in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(palette.accent.opacity(0.28)))
                .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("generating")
                .transition(messageTransition)
            }
        }
        .animation(.easeOut(duration: 0.16), value: showPreparing)
        .allowsHitTesting(false)
    }

    private var controls: some View {
        let padHeight = directionSize * 3 + controlSpacing * 2
        let panelHeight = classic ? padHeight : padHeight + controlSpacing + guidanceHeight
        let result = LevelResult(game, classic: classic)
        return VStack(spacing: 10) {
            // Only the contents of the fixed slot transition, never the board or the outer layout.
            ZStack {
                if let result {
                    ResultCard(result: result, style: appearance.style, progress: reduceMotion || markDrawn ? 1 : 0,
                               primaryAction: result.kind == .victory ? game.next : game.restart,
                               undo: game.undo, restart: requestRestart)
                        .zIndex(1)
                        .transition(panelTransition(result: true))
                } else {
                    movementPanel.transition(panelTransition(result: false))
                }
            }
            .animation(.easeOut(duration: 0.14), value: result != nil)
            .frame(height: panelHeight)
            if classic { classicActions }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var movementPanel: some View {
        VStack(spacing: controlSpacing) {
            if !classic {
                ZStack { guidance }
                    .frame(height: guidanceHeight)
                    .animation(.easeOut(duration: 0.18), value: game.message)
            }
            HStack(spacing: classic ? 14 : 12) {
                if !appearance.arrowsOnRight { directionPad }
                if classic { classicGuidance } else { actionColumn }
                if appearance.arrowsOnRight { directionPad }
            }
            .buttonStyle(PlayKeyStyle(isSliding: game.isAnimating, radius: appearance.style.keyRadius))
        }
    }

    private var classicGuidance: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { showAudio = true } label: {
                Label("Audio.Title".localized, systemImage: soundIcon)
                    .font(.system(size: 12, weight: .medium))
            }.buttonStyle(SoftButton()).accessibilityIdentifier("audio-settings")
            guidance
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.20), value: game.message)
        .frame(maxWidth: .infinity, alignment: appearance.arrowsOnRight ? .trailing : .leading)
    }

    @ViewBuilder private var guidance: some View {
        if !game.message.isEmpty {
            Text(game.message)
                .font(.system(size: classic ? 11 : 12, weight: .medium)).foregroundStyle(palette.gold)
                .lineLimit(classic ? 4 : 2).minimumScaleFactor(0.8)
                .multilineTextAlignment(classic ? .leading : .center)
                .accessibilityIdentifier("guidance")
                .id(game.message)
                .transition(messageTransition)
        }
    }

    private var classicActions: some View {
        HStack(spacing: 10) {
            Button { game.undo() } label: {
                Label("Button.Undo".localized, systemImage: "arrow.uturn.backward").frame(maxWidth: .infinity)
            }.disabled(game.actions.isEmpty).opacity(game.actions.isEmpty ? 0.4 : 1).accessibilityIdentifier("undo")
            Button(action: requestRestart) {
                Image(systemName: "arrow.counterclockwise")
            }.accessibilityLabel("Button.Restart".localized).accessibilityIdentifier("restart")
            Button { game.showHint() } label: {
                Label("Button.Hint".localized, systemImage: "lightbulb").frame(maxWidth: .infinity)
            }.disabled(game.finished || game.isAnimating).accessibilityIdentifier("hint")
        }
        .font(.system(size: 12, weight: .medium))
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .buttonStyle(SoftButton())
    }

    private func requestRestart() {
        if game.moves == 0 { game.restart() } else { confirmRestart = true }
    }

    private var actionColumn: some View {
        VStack(spacing: controlSpacing) {
            actionButton("Button.Undo", icon: "arrow.uturn.backward", id: "undo", action: game.undo)
                .disabled(game.actions.isEmpty)
            actionButton("Button.Hint", icon: "lightbulb", id: "hint", action: game.showHint)
                .disabled(game.finished || game.isAnimating)
            actionButton("Button.Restart", icon: "arrow.counterclockwise", id: "restart", action: requestRestart)
                .disabled(game.actions.isEmpty)
        }
    }

    private func actionButton(_ title: String, icon: String, id: String, action: @escaping () -> Void) -> some View {
        let shape = RoundedRectangle(cornerRadius: appearance.style.keyRadius)
        return Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 16)).frame(width: 19)
                Text(title.localized).font(.system(size: 13, weight: .medium, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
            .padding(.horizontal, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: directionSize)
            .offset(y: appearance.style == .keycaps ? -2 : 0)
            .background { keyBackground() }
            .contentShape(shape)
        }
        .accessibilityLabel(title.localized)
        .accessibilityIdentifier(id)
    }

    private var directionSize: CGFloat {
        #if os(iOS)
        56
        #else
        44
        #endif
    }

    @ViewBuilder private func keyBackground(suggested: Bool = false) -> some View {
        let radius = appearance.style.keyRadius
        if appearance.style == .keycaps {
            Keycap(color: suggested ? palette.gold : palette.tile, radius: radius, depth: 4)
        } else {
            let shape = RoundedRectangle(cornerRadius: radius)
            shape.fill(suggested ? palette.gold : palette.panel)
            if appearance.style == .blueprint {
                shape.strokeBorder(palette.secondary.opacity(0.38))
            }
        }
    }

    private var directionPad: some View {
        let grid: [[Direction?]] = [[.northWest, .north, .northEast], [.west, nil, .east], [.southWest, .south, .southEast]]
        return VStack(spacing: controlSpacing) {
            ForEach(0..<3) { row in
                HStack(spacing: controlSpacing) {
                    ForEach(0..<3) { column in
                        if let direction = grid[row][column] {
                            let suggested = game.hint?.direction == direction
                            Button { game.move(direction) } label: {
                                Image(systemName: direction.symbol)
                                    .font(.system(size: directionSize * 0.4, weight: .medium))
                                    .foregroundStyle(suggested ? palette.background : palette.accent)
                                    .frame(width: directionSize, height: directionSize)
                                    .offset(y: appearance.style == .keycaps ? -2 : 0)
                                    .background { keyBackground(suggested: suggested) }
                                    .contentShape(Rectangle())
                            }
                            .disabled(game.isAnimating)
                            .accessibilityLabel(directionName(direction))
                            .accessibilityIdentifier("direction-\(direction.rawValue)")
                        } else {
                            Image(systemName: "sparkle").foregroundStyle(palette.accent.opacity(0.45))
                                .frame(width: directionSize, height: directionSize).accessibilityHidden(true)
                        }
                    }
                }
            }
        }
    }

    private func stat(_ icon: String, _ text: String, color: Color) -> some View {
        Label(text, systemImage: icon).font(.system(size: 13, weight: .medium, design: .monospaced))
            .foregroundStyle(color).padding(.leading, 12)
    }
    private func directionName(_ d: Direction) -> String {
        let keys = ["Direction.North", "Direction.NorthEast", "Direction.East", "Direction.SouthEast", "Direction.South", "Direction.SouthWest", "Direction.West", "Direction.NorthWest"]
        return keys[d.rawValue].localized
    }

    private var difficultyPicker: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Difficulty.Description".localized).font(.callout).foregroundStyle(palette.secondary)
                        #if DEBUG
                        .modifier(ScreenshotReadiness(sheet: true))
                        #endif
                    ForEach(Difficulty.allCases, id: \.self) { mode in
                        Button {
                            if mode != game.difficulty { game.newPuzzle(mode) }
                            showDifficulty = false
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(mode.titleKey.localized).font(.headline)
                                    Spacer()
                                    Text("Difficulty.Count".localized(game.count(mode)))
                                        .monospacedDigit().accessibilityIdentifier("count-\(mode.rawValue)")
                                }
                                Text("Difficulty.\(mode.rawValue).Detail".localized).font(.caption)
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(SoftButton(highlighted: mode == game.difficulty))
                        .accessibilityIdentifier("mode-\(mode.rawValue)")
                    }
                    Button {
                        game.newPuzzle()
                        showDifficulty = false
                    } label: {
                        Label("Button.OtherPuzzle".localized, systemImage: "shuffle").frame(maxWidth: .infinity)
                    }.buttonStyle(SoftButton()).accessibilityIdentifier("other-puzzle")
                }.padding(20)
            }
            .background(palette.background)
            .navigationTitle("Difficulty.Title".localized)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Button.Done".localized) { showDifficulty = false } } }
        }
        .frame(minWidth: 300, idealWidth: 420, minHeight: 340, idealHeight: 460)
    }

    private var help: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(game.lesson).font(.callout).foregroundStyle(palette.accent)
                    Text("Help.Intro".localized)
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                    helpRow("Help.Direction.Title".localized, "Help.Direction.Body".localized) {
                        BoardTile(style: appearance.style, kind: .stop, cell: 40)
                    }
                    helpRow("Help.Crystals.Title".localized, "Help.Crystals.Body".localized) {
                        BoardTile(style: appearance.style, kind: .floor, cell: 40, gem: true)
                        BoardTile(style: appearance.style, kind: .floor, cell: 40, exit: true, open: true)
                    }
                    helpRow("Help.Hazards.Title".localized, "Help.Hazards.Body".localized) {
                        BoardTile(style: appearance.style, kind: .hazard, cell: 40)
                    }
                    Text("Help.Par.Body".localized)
                        .font(.system(size: 13)).foregroundStyle(palette.secondary)
                    NavigationLink { AboutView() } label: {
                        Label("About.Title".localized, systemImage: "info.circle")
                    }.buttonStyle(SoftButton()).accessibilityIdentifier("about")
                    NavigationLink { PrivacyView() } label: {
                        Label("Privacy.Title".localized, systemImage: "hand.raised")
                    }.buttonStyle(SoftButton()).accessibilityIdentifier("privacy")
                    #if os(macOS)
                    Text("Help.Keyboard".localized)
                        .font(.system(size: 13)).foregroundStyle(palette.secondary)
                    #endif
                }.padding(24)
            }
            .background(palette.background)
            .navigationTitle("Help.Title".localized)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Button.Play".localized) { showHelp = false } } }
        }.frame(minWidth: 300, idealWidth: 420, minHeight: 340, idealHeight: 450)
    }

    private var audioSettings: some View {
        NavigationStack {
            Form {
                Toggle("Audio.Effects".localized, isOn: $audio.effectsEnabled)
                    .accessibilityIdentifier("audio-effects")
                Toggle("Audio.Ambience".localized, isOn: $audio.ambienceEnabled)
                    .accessibilityIdentifier("audio-ambience")
                Text("Audio.Description".localized).font(.footnote).foregroundStyle(palette.secondary)
            }
            .navigationTitle("Audio.Title".localized)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Button.Done".localized) { showAudio = false } } }
        }.frame(minWidth: 300, idealWidth: 380, minHeight: 260, idealHeight: 300)
    }

    private func helpRow<Sample: View>(_ title: String, _ detail: String, @ViewBuilder samples: () -> Sample) -> some View {
        HStack(alignment: .top, spacing: 15) {
            VStack(spacing: 6) {
                Group { samples() }.frame(width: 40, height: 40)
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline)
                Text(detail).font(.system(size: 14)).foregroundStyle(palette.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    #if os(macOS)
    private var keyboardShortcuts: some View {
        Group {
            ForEach(Array(zip(Direction.allCases, ["w", "e", "d", "c", "x", "z", "a", "q"])), id: \.0) { direction, key in
                Button("") { game.move(direction) }.keyboardShortcut(KeyEquivalent(Character(key)), modifiers: [])
            }
            Button("") { game.move(.north) }.keyboardShortcut(.upArrow, modifiers: [])
            Button("") { game.move(.east) }.keyboardShortcut(.rightArrow, modifiers: [])
            Button("") { game.move(.south) }.keyboardShortcut(.downArrow, modifiers: [])
            Button("") { game.move(.west) }.keyboardShortcut(.leftArrow, modifiers: [])
        }.hidden().disabled(showHelp || showDifficulty || showAudio || showAppearance || confirmRestart)
    }
    #endif
}

/// Keep the slide lock accessible without dimming the entire pad on every move.
private struct PlayKeyStyle: ButtonStyle {
    let isSliding: Bool
    let radius: CGFloat
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.gamePalette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                if configuration.isPressed {
                    RoundedRectangle(cornerRadius: radius)
                        .fill(palette.accent.opacity(0.14))
                        .allowsHitTesting(false)
                }
            }
            .opacity(isEnabled || isSliding ? 1 : 0.4)
    }
}
