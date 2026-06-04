//
//  CompactConsoleComponents.swift
//  SpeechToText
//
//  Tight, calm UI components for the macOS console workspace.
//

import SwiftUI

enum ConsoleLayout {
    static let pagePadding: CGFloat = 24
    static let sectionSpacing: CGFloat = 16
    static let itemSpacing: CGFloat = 12
    static let mainCornerRadius: CGFloat = 20
    static let smallCornerRadius: CGFloat = 12
    static let buttonCornerRadius: CGFloat = 10
}

struct SciFiBackgroundView: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: backgroundColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [TechPalette.cyan.opacity(colorScheme == .dark ? 0.08 : 0.05), .clear],
                center: .topLeading,
                startRadius: 8,
                endRadius: 500
            )
            .blur(radius: 4)

            RadialGradient(
                colors: [TechPalette.mint.opacity(colorScheme == .dark ? 0.05 : 0.03), .clear],
                center: .bottomTrailing,
                startRadius: 8,
                endRadius: 520
            )
            .blur(radius: 4)

            ConsoleNoiseOverlay(opacity: colorScheme == .dark ? 0.045 : 0.02)
            ConsoleScanlineOverlay(opacity: colorScheme == .dark ? 0.03 : 0.012)
        }
        .ignoresSafeArea()
    }

    private var backgroundColors: [Color] {
        if colorScheme == .dark {
            return [
                Color(red: 0.035, green: 0.045, blue: 0.075),
                Color(red: 0.026, green: 0.034, blue: 0.056),
                Color.black
            ]
        } else {
            return [
                Color(red: 0.97, green: 0.98, blue: 1.0),
                Color(red: 0.92, green: 0.95, blue: 0.98),
                Color(red: 0.84, green: 0.90, blue: 0.96)
            ]
        }
    }
}

struct AppToolbarView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Binding var selectedMode: Int
    let title: String
    let subtitle: String
    let statusLabel: String
    let statusTint: Color
    let statusPulsing: Bool
    let languageLabel: String

    var body: some View {
        TechPanel(cornerRadius: ConsoleLayout.mainCornerRadius) {
            HStack(spacing: ConsoleLayout.sectionSpacing) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(.primary)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 12)

                Picker("", selection: $selectedMode) {
                    Text(L10n.commonRealtime).tag(0)
                    Text(L10n.commonPushToTalk).tag(1)
                }
                .pickerStyle(.segmented)
                .frame(width: 260)

                Spacer(minLength: 12)

                HStack(spacing: 8) {
                    ToolbarChip(label: languageLabel, systemImage: "globe")
                    ToolbarChip(label: L10n.themeLabel(isDark: colorScheme == .dark), systemImage: "circle.lefthalf.filled")
                    StatusBadgeView(label: statusLabel, tint: statusTint, pulsing: statusPulsing)
                }
            }
        }
    }
}

struct ToolbarChip: View {
    let label: String
    let systemImage: String

    var body: some View {
        Label(label, systemImage: systemImage)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.vertical, 7)
            .padding(.horizontal, 10)
            .background(
                Capsule(style: .continuous)
                    .fill(.thinMaterial)
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}

struct StatusBadgeView: View {
    let label: String
    let tint: Color
    var pulsing: Bool = false

    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(tint)
                .frame(width: 7, height: 7)
                .scaleEffect(pulsing ? 1.15 : 1.0)
                .animation(pulsing ? .easeInOut(duration: 0.9).repeatForever(autoreverses: true) : .default, value: pulsing)

            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .padding(.vertical, 7)
        .padding(.horizontal, 10)
        .background(
            Capsule(style: .continuous)
                .fill(tint.opacity(0.12))
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(tint.opacity(0.18), lineWidth: 1)
        )
    }
}

struct CompactStatsView: View {
    let items: [CompactStatItem]

    var body: some View {
        HStack(spacing: ConsoleLayout.itemSpacing) {
            ForEach(items) { item in
                CompactStatCard(item: item)
            }
        }
    }
}

struct CompactStatItem: Identifiable {
    let id = UUID()
    let label: String
    let value: String
    let systemImage: String
    let tint: Color
}

private struct CompactStatCard: View {
    let item: CompactStatItem

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: item.systemImage)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(item.tint)
                .frame(width: 22, height: 22)
                .background(item.tint.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 1) {
                Text(item.label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(item.value)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: ConsoleLayout.smallCornerRadius, style: .continuous)
                .fill(.thinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: ConsoleLayout.smallCornerRadius, style: .continuous)
                .stroke(item.tint.opacity(0.14), lineWidth: 1)
        )
    }
}

struct TranscriptEditorView: View {
    @Binding var text: String
    let placeholderTitle: String
    let placeholderSubtitle: String
    let statusLabel: String
    let statusTint: Color
    let signalLevel: Float
    let signalActive: Bool
    let minHeight: CGFloat

    var body: some View {
        TechPanel(cornerRadius: ConsoleLayout.mainCornerRadius) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    StatusBadgeView(label: statusLabel, tint: statusTint, pulsing: signalActive)
                    Spacer()
                    Text(signalActive ? L10n.commonMicListening : L10n.commonMicReady)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                if signalActive {
                    LiveWaveformStrip(level: signalLevel, active: signalActive)
                        .frame(height: 44)
                }

                ZStack(alignment: .topLeading) {
                    TextEditor(text: $text)
                        .font(.system(size: 15.5, weight: .medium, design: .rounded))
                        .foregroundStyle(.primary)
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, 2)
                        .padding(.vertical, 6)
                        .frame(minHeight: minHeight)
                        .background(Color.clear)

                    if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(placeholderTitle)
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(placeholderSubtitle)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 16)
                        .padding(.horizontal, 12)
                        .allowsHitTesting(false)
                    }
                }
            }
        }
    }
}

struct BottomActionBarView: View {
    let primaryTitle: String
    let primarySystemImage: String
    let primaryTint: Color
    let isPrimaryHighlighted: Bool
    let onPrimary: () -> Void
    let onClear: () -> Void
    let onCopy: () -> Void
    let onSave: () -> Void
    let isClearDisabled: Bool
    let isCopyDisabled: Bool
    let isSaveDisabled: Bool

    var body: some View {
        TechPanel(cornerRadius: ConsoleLayout.mainCornerRadius) {
            HStack(spacing: 10) {
                PrimaryActionButton(
                    title: primaryTitle,
                    systemImage: primarySystemImage,
                    tint: primaryTint,
                    highlighted: isPrimaryHighlighted,
                    action: onPrimary
                )

                SecondaryActionButton(
                    title: L10n.commonClear,
                    systemImage: "trash",
                    tint: TechPalette.amber,
                    action: onClear
                )
                .disabled(isClearDisabled)

                SecondaryActionButton(
                    title: L10n.commonCopy,
                    systemImage: "doc.on.doc",
                    tint: TechPalette.mint,
                    action: onCopy
                )
                .disabled(isCopyDisabled)

                SecondaryActionButton(
                    title: L10n.commonSave,
                    systemImage: "square.and.arrow.down",
                    tint: TechPalette.cyan,
                    action: onSave
                )
                .disabled(isSaveDisabled)

                Spacer(minLength: 0)
            }
        }
    }
}

struct PrimaryActionButton: View {
    let title: String
    let systemImage: String
    let tint: Color
    let highlighted: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .frame(minWidth: 150)
        }
        .buttonStyle(PrimaryActionStyle(tint: tint, highlighted: highlighted))
    }
}

struct SecondaryActionButton: View {
    let title: String
    let systemImage: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .frame(minWidth: 92)
        }
        .buttonStyle(SecondaryActionStyle(tint: tint))
    }
}

private struct PrimaryActionStyle: ButtonStyle {
    let tint: Color
    let highlighted: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.vertical, 11)
            .padding(.horizontal, 14)
            .background(
                RoundedRectangle(cornerRadius: ConsoleLayout.buttonCornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                tint.opacity(highlighted ? 0.96 : 0.86),
                                tint.opacity(0.72)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: ConsoleLayout.buttonCornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.15), lineWidth: 1)
            )
            .shadow(color: tint.opacity(configuration.isPressed ? 0.14 : 0.24), radius: 10, y: 4)
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
    }
}

private struct SecondaryActionStyle: ButtonStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.primary)
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: ConsoleLayout.buttonCornerRadius, style: .continuous)
                    .fill(.thinMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: ConsoleLayout.buttonCornerRadius, style: .continuous)
                    .stroke(tint.opacity(0.15), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.94 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.99 : 1.0)
    }
}

struct HoldToTalkButton: View {
    let isRecording: Bool
    let level: Float
    let onPressDown: () -> Void
    let onPressUp: () -> Void

    @State private var isPressing = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            isRecording ? TechPalette.rose : TechPalette.cyan,
                            isRecording ? TechPalette.amber : TechPalette.mint
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 104, height: 104)
                .shadow(color: (isRecording ? TechPalette.rose : TechPalette.cyan).opacity(0.18),
                        radius: isRecording ? 14 : 10, y: 6)

            Circle()
                .stroke(TechPalette.cyan.opacity(isRecording ? 0.28 : 0.12), lineWidth: 1)
                .frame(width: 132, height: 132)
                .scaleEffect(isRecording ? 1.04 + CGFloat(level) * 0.04 : 0.98)
                .opacity(isRecording ? 1 : 0.65)

            Image(systemName: isRecording ? "waveform" : "mic.fill")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: 144, height: 144)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !isPressing else { return }
                    isPressing = true
                    onPressDown()
                }
                .onEnded { _ in
                    isPressing = false
                    onPressUp()
                }
        )
    }
}

struct StatusLineView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ConsoleNoiseOverlay: View {
    var opacity: Double = 0.05

    var body: some View {
        Canvas { context, size in
            let rows = Int(size.height / 6)
            let cols = Int(size.width / 6)
            var seed: UInt64 = 0xA11CE

            func next() -> Double {
                seed = seed &* 6364136223846793005 &+ 1
                return Double((seed >> 33) % 1000) / 1000.0
            }

            for row in 0..<rows {
                for col in 0..<cols {
                    let value = next()
                    let alpha = value * opacity
                    let rect = CGRect(x: CGFloat(col * 6), y: CGFloat(row * 6), width: 2, height: 2)
                    context.fill(Path(rect), with: .color(.white.opacity(alpha)))
                }
            }
        }
        .blendMode(.overlay)
        .allowsHitTesting(false)
    }
}

struct ConsoleScanlineOverlay: View {
    var opacity: Double = 0.03
    @State private var position: CGFloat = -1

    var body: some View {
        GeometryReader { proxy in
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.clear,
                            TechPalette.cyan.opacity(opacity),
                            Color.clear
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 96)
                .blur(radius: 10)
                .offset(y: position * (proxy.size.height + 120))
                .blendMode(.screen)
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.linear(duration: 10).repeatForever(autoreverses: false)) {
                position = 1.1
            }
        }
    }
}
