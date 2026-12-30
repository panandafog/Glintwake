import SwiftUI

struct AppearanceView: View {
    @Environment(Appearance.self) private var appearance
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    private var palette: Palette { appearance.palette }

    var body: some View {
        @Bindable var settings = appearance
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    section("Appearance.Styles", columns: 2) {
                        ForEach(BoardStyle.allCases, id: \.self) { style in
                            choice(style.title, id: "style-" + style.rawValue, selected: appearance.style == style) {
                                appearance.style = style
                            } sample: {
                                StyleSample(style: style)
                            }
                        }
                    }
                    section("Appearance.Colors", columns: 3) {
                        ForEach(GameTheme.allCases, id: \.self) { theme in
                            choice(theme.title, id: "theme-" + theme.rawValue, selected: appearance.theme == theme) {
                                appearance.theme = theme
                            } sample: {
                                colorSample(theme.palette)
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Appearance.Arrows".localized).font(.headline)
                        Picker("Appearance.Arrows".localized, selection: $settings.arrowsOnRight) {
                            Text("Appearance.Left".localized).tag(false)
                            Text("Appearance.Right".localized).tag(true)
                        }
                        .labelsHidden().pickerStyle(.segmented)
                        #if os(macOS)
                        // AppKit draws white selected text even on a very pale accent.
                        .tint(palette.scheme == .dark ? nil : palette.accent)
                        #endif
                        .accessibilityIdentifier("arrow-side")
                    }
                    Button("Appearance.Reset".localized) { appearance.restoreDefaults() }
                        .buttonStyle(.plain)
                        .font(.callout.weight(.medium))
                        .foregroundStyle(palette.accent)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .accessibilityIdentifier("appearance-reset")
                }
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
        .preferredColorScheme(palette.scheme)
        .tint(palette.accent)
    }

    private func section<Content: View>(_ key: String, columns: Int, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(key.localized).font(.headline)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8),
                                     count: typeSize.isAccessibilitySize ? 1 : columns), spacing: 8) {
                content()
            }
        }
    }

    private func choice<Sample: View>(_ title: String, id: String, selected: Bool,
                                      action: @escaping () -> Void, @ViewBuilder sample: () -> Sample) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                sample().accessibilityHidden(true)
                HStack(spacing: 3) {
                    Text(title).font(.subheadline.weight(.medium))
                        .lineLimit(1).minimumScaleFactor(0.75)
                    Spacer(minLength: 0)
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 15, weight: .semibold)).foregroundStyle(palette.accent)
                    }
                }
            }
            .padding(9)
            .background(palette.panel, in: RoundedRectangle(cornerRadius: 15))
            .overlay {
                RoundedRectangle(cornerRadius: 15).strokeBorder(selected ? palette.accent : .clear, lineWidth: 2)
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
        let spacing: CGFloat = style == .blueprint ? 0 : 2
        Grid(horizontalSpacing: spacing, verticalSpacing: spacing) {
            GridRow {
                BoardTile(style: style, kind: .floor, cell: 32)
                    .overlay { Traveller(style: style, cell: 32) }
                BoardTile(style: style, kind: .wall, cell: 32)
                BoardTile(style: style, kind: .floor, cell: 32, gem: true)
            }
            GridRow {
                BoardTile(style: style, kind: .stop, cell: 32)
                BoardTile(style: style, kind: .hazard, cell: 32)
                BoardTile(style: style, kind: .floor, cell: 32, exit: true)
            }
        }
        .frame(width: 99, height: 66)
        .frame(maxWidth: .infinity)
    }
}
