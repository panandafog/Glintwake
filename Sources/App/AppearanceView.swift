import SwiftUI
#if os(iOS)
import UIKit
#endif

struct AppearanceSheet: ViewModifier {
    @Binding var isPresented: Bool

    #if os(iOS)
    @Environment(Appearance.self) private var appearance
    @State private var initialIcon: BoardIcon?
    @State private var changeFailed = false

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isPresented, onDismiss: finishEditing) {
                AppearanceView()
                    .onAppear {
                        if initialIcon == nil { initialIcon = appearance.homeIcon }
                    }
            }
            .alert("Appearance.Icon.Error".localized, isPresented: $changeFailed) {
                Button("Appearance.Icon.Retry".localized) { updateHomeIcon() }
                Button("OK", role: .cancel) {}
            } message: {
                Text("Appearance.Icon.Saved".localized)
            }
    }

    private func finishEditing() {
        defer { initialIcon = nil }
        // Choosing multiple swatches produces at most one system notification.
        // Opening the sheet, changing only brightness and backgrounding never write an icon.
        guard let initialIcon, initialIcon != appearance.homeIcon else { return }
        updateHomeIcon()
    }

    private func updateHomeIcon() {
        #if DEBUG
        // Never change a developer's real Home Screen during fixture or UI test runs.
        guard !ScreenshotSupport.isRequested, !ProcessInfo.processInfo.arguments.contains("--ui-testing") else { return }
        #endif
        let app = UIApplication.shared
        let name = appearance.homeIcon.alternateName
        guard app.supportsAlternateIcons, app.alternateIconName != name else { return }
        Task {
            do {
                try await app.setAlternateIconName(name)
            } catch {
                changeFailed = true
            }
        }
    }
    #else
    func body(content: Content) -> some View {
        content.sheet(isPresented: $isPresented) { AppearanceView() }
    }
    #endif
}

struct AppearanceView: View {
    @Environment(Appearance.self) private var appearance
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.gamePalette) private var palette

    var body: some View {
        @Bindable var settings = appearance
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Appearance.Styles".localized).font(.headline)
                            #if DEBUG
                            .modifier(ScreenshotReadiness(sheet: true))
                            #endif
                        styleGrid
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Appearance.Colors".localized).font(.headline)
                            Spacer(minLength: 4)
                            if appearance.mode == .automatic && !typeSize.isAccessibilitySize {
                                Label("Appearance.System".localized, systemImage: palette.scheme == .dark ? "moon.fill" : "sun.max.fill")
                                    .font(.caption).foregroundStyle(palette.secondary)
                                    .accessibilityValue(palette.modeTitle)
                                    .accessibilityIdentifier("system-appearance")
                            }
                        }
                        Picker("Appearance.Mode".localized, selection: $settings.mode) {
                            ForEach(AppearanceMode.allCases, id: \.self) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .labelsHidden().pickerStyle(.segmented)
                        .accessibilityIdentifier("appearance-mode")
                        colorGrid
                    }
                    #if os(iOS)
                    if UIApplication.shared.supportsAlternateIcons {
                        Toggle(isOn: $settings.matchHomeIcon) {
                            HStack(spacing: 12) {
                                BoardIconArt(icon: appearance.homeIcon)
                                    .scaleEffect(0.375)
                                    .frame(width: 48, height: 48)
                                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Appearance.Icon.Title".localized).font(.subheadline.weight(.semibold))
                                    Text("Appearance.Icon.Note".localized).font(.caption)
                                        .foregroundStyle(palette.secondary)
                                }
                                .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .accessibilityLabel("Appearance.Icon.Title".localized)
                        .accessibilityHint("Appearance.Icon.Note".localized)
                        .accessibilityIdentifier("match-home-icon")
                    }
                    #endif
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Appearance.Arrows".localized).font(.headline)
                        Picker("Appearance.Arrows".localized, selection: $settings.arrowsOnRight) {
                            Text("Appearance.Left".localized).tag(false)
                            Text("Appearance.Right".localized).tag(true)
                        }
                        .labelsHidden().pickerStyle(.segmented)
                        .accessibilityIdentifier("arrow-side")
                    }
                    Button("Appearance.Reset".localized) { appearance.restoreDefaults() }
                        .buttonStyle(.plain)
                        .font(.callout.weight(.medium))
                        .foregroundStyle(palette.accent)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .accessibilityIdentifier("appearance-reset")
                }
                #if os(macOS)
                // AppKit draws white selected text even on a very pale accent.
                .tint(palette.scheme == .dark ? nil : palette.accent)
                #endif
                .padding(16)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .background(palette.background)
            .foregroundStyle(palette.primary)
            .navigationTitle("Appearance.Title".localized)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Button.Done".localized) { dismiss() }
                        .accessibilityIdentifier("appearance-done")
                }
            }
        }
        .frame(minWidth: 300, idealWidth: 420, minHeight: 300, idealHeight: 540)
        // Follow the game window even when returning to Auto from a forced scheme.
        .preferredColorScheme(palette.scheme)
    }

    private var styleGrid: some View {
        grid(columns: typeSize >= .xxLarge ? 2 : 4) {
            ForEach(BoardStyle.allCases, id: \.self) { style in
                choice(style.title, id: "style-" + style.rawValue, selected: appearance.style == style, compact: true) {
                    appearance.style = style
                } sample: {
                    StyleSample(style: style)
                }
            }
        }
    }

    private var colorGrid: some View {
        grid(columns: 3) {
            ForEach(GameTheme.allCases, id: \.self) { theme in
                choice(theme.title, id: "theme-" + theme.rawValue, selected: appearance.theme == theme) {
                    appearance.theme = theme
                } sample: {
                    colorSample(theme.palette(for: palette.scheme))
                }
            }
        }
    }

    private func grid<Content: View>(columns: Int, @ViewBuilder content: () -> Content) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8),
                                 count: typeSize.isAccessibilitySize ? 1 : columns), spacing: 8) {
            content()
        }
    }

    private func choice<Sample: View>(_ title: String, id: String, selected: Bool, compact: Bool = false,
                                      action: @escaping () -> Void, @ViewBuilder sample: () -> Sample) -> some View {
        Button(action: action) {
            VStack(spacing: compact ? 5 : 7) {
                sample().accessibilityHidden(true)
                HStack(spacing: 3) {
                    Text(title).font(compact ? .footnote.weight(.semibold) : .subheadline.weight(.medium))
                        .lineLimit(1).minimumScaleFactor(0.75)
                    if !compact { Spacer(minLength: 0) }
                    if selected && !compact {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 15, weight: .semibold)).foregroundStyle(palette.accent)
                    }
                }
                .foregroundStyle(compact && selected ? palette.accent : palette.primary)
            }
            .padding(compact ? 6 : 9)
            .background(palette.panel, in: RoundedRectangle(cornerRadius: 15))
            .overlay {
                RoundedRectangle(cornerRadius: 15).strokeBorder(selected ? palette.accent : .clear, lineWidth: 2)
            }
            .overlay(alignment: .topTrailing) {
                if selected && compact {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(palette.accent)
                        .background(palette.background, in: Circle())
                        .offset(x: 2, y: -2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(id)
    }

    private func colorSample(_ colors: Palette) -> some View {
        HStack(spacing: 5) {
            Circle().fill(colors.accent)
            Image(systemName: "diamond.fill").foregroundStyle(colors.gold)
            Image(systemName: "burst.fill").foregroundStyle(colors.coral)
        }
        .font(.system(size: 13))
        .frame(width: 56, height: 14)
        .frame(maxWidth: .infinity, minHeight: 32)
        .background(colors.background, in: RoundedRectangle(cornerRadius: 8))
    }
}

private struct StyleSample: View {
    let style: BoardStyle

    var body: some View {
        GeometryReader { geo in
            let cell = min(geo.size.width, geo.size.height) / 2
            let gap = style.gap(for: cell)
            Grid(horizontalSpacing: gap, verticalSpacing: gap) {
                GridRow {
                    BoardTile(style: style, kind: .floor, cell: cell, occupied: true)
                        .overlay { Traveller(style: style, cell: cell) }
                    BoardTile(style: style, kind: .wall, cell: cell)
                }
                GridRow {
                    BoardTile(style: style, kind: .stop, cell: cell, variation: 2)
                    BoardTile(style: style, kind: .floor, cell: cell, gem: true, variation: 4)
                }
            }
            .frame(width: cell * 2 - gap, height: cell * 2 - gap)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 60)
    }
}
