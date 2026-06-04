//
//  TechDesignSystem.swift
//  SpeechToText
//
//  Shared visual system for the futuristic UI.
//

import SwiftUI

enum TechPalette {
    static let cyan = Color(red: 0.20, green: 0.90, blue: 0.96)
    static let mint = Color(red: 0.26, green: 0.96, blue: 0.72)
    static let lime = Color(red: 0.72, green: 1.00, blue: 0.36)
    static let amber = Color(red: 1.00, green: 0.72, blue: 0.22)
    static let rose = Color(red: 1.00, green: 0.42, blue: 0.56)
    static let deepSky = Color(red: 0.06, green: 0.12, blue: 0.24)
    static let ink = Color(red: 0.03, green: 0.05, blue: 0.11)
}

struct TechBackgroundView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var animate = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: backgroundColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [
                    TechPalette.cyan.opacity(colorScheme == .dark ? 0.22 : 0.16),
                    .clear
                ],
                center: .topLeading,
                startRadius: 20,
                endRadius: 520
            )
            .offset(x: animate ? -120 : -60, y: animate ? -80 : -40)
            .blur(radius: 8)

            RadialGradient(
                colors: [
                    TechPalette.mint.opacity(colorScheme == .dark ? 0.18 : 0.12),
                    .clear
                ],
                center: .bottomTrailing,
                startRadius: 20,
                endRadius: 540
            )
            .offset(x: animate ? 140 : 90, y: animate ? 120 : 70)
            .blur(radius: 12)

            GridOverlay()

            VStack {
                HStack {
                    Spacer()
                    FloatingOrb(color: TechPalette.cyan.opacity(0.42), size: 260, xOffset: 140, yOffset: -140, animate: animate)
                }
                Spacer()
                HStack {
                    FloatingOrb(color: TechPalette.mint.opacity(0.28), size: 220, xOffset: -120, yOffset: 120, animate: animate)
                    Spacer()
                }
            }
            .blur(radius: 30)
            .padding(36)
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 7).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }

    private var backgroundColors: [Color] {
        if colorScheme == .dark {
            return [
                TechPalette.ink,
                TechPalette.deepSky.opacity(0.98),
                Color.black
            ]
        } else {
            return [
                Color(red: 0.96, green: 0.98, blue: 1.0),
                Color(red: 0.88, green: 0.94, blue: 0.99),
                Color(red: 0.80, green: 0.90, blue: 0.96)
            ]
        }
    }
}

private struct FloatingOrb: View {
    let color: Color
    let size: CGFloat
    let xOffset: CGFloat
    let yOffset: CGFloat
    let animate: Bool

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .offset(x: animate ? xOffset : xOffset * 0.72, y: animate ? yOffset : yOffset * 0.72)
    }
}

private struct GridOverlay: View {
    var body: some View {
        GeometryReader { proxy in
            let step: CGFloat = 34
            let width = proxy.size.width
            let height = proxy.size.height

            Path { path in
                var x: CGFloat = 0
                while x <= width {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: height))
                    x += step
                }

                var y: CGFloat = 0
                while y <= height {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: width, y: y))
                    y += step
                }
            }
            .stroke(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.08),
                        Color.white.opacity(0.015)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 1
            )
            .blendMode(.screen)
        }
        .mask(
            LinearGradient(
                colors: [Color.black.opacity(0.8), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}

struct TechPanel<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let cornerRadius: CGFloat
    let content: Content

    init(cornerRadius: CGFloat = 28, @ViewBuilder content: () -> Content) {
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    var body: some View {
        content
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(colorScheme == .dark ? 0.22 : 0.34),
                                TechPalette.cyan.opacity(0.34),
                                Color.white.opacity(0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.35 : 0.10),
                radius: 26,
                y: 12
            )
    }
}

struct TechSectionHeader: View {
    let eyebrow: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(eyebrow.uppercased())
                .font(.caption.weight(.semibold))
                .kerning(2.2)
                .foregroundStyle(TechPalette.cyan)

            Text(title)
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Text(subtitle)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }
}

struct MetricPill: View {
    let label: String
    let value: String
    let icon: String
    var tint: Color = TechPalette.cyan

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(tint.opacity(0.18))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(tint)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.thinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(tint.opacity(0.18), lineWidth: 1)
        )
    }
}

struct StatusChip: View {
    let label: String
    let tint: Color
    let pulsing: Bool

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(tint)
                .frame(width: 10, height: 10)
                .scaleEffect(pulsing ? 1.25 : 1.0)
                .shadow(color: tint.opacity(0.6), radius: pulsing ? 10 : 4)
                .animation(
                    pulsing ? .easeInOut(duration: 0.9).repeatForever(autoreverses: true) : .default,
                    value: pulsing
                )

            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            Capsule(style: .continuous)
                .fill(tint.opacity(0.14))
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(tint.opacity(0.24), lineWidth: 1)
        )
    }
}

struct ConsoleTopBar: View {
    let title: String
    let subtitle: String
    let modeLabel: String
    let modeHint: String

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 12)

                HStack(spacing: 10) {
                    StatusChip(label: modeLabel, tint: TechPalette.cyan, pulsing: true)
                    Text(modeHint)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }

            DataStreamRibbon(
                languageLabel: languageLabel,
                themeLabel: L10n.themeLabel(isDark: colorScheme == .dark),
                modeLabel: modeLabel,
                hint: modeHint
            )
        }
    }

    private var languageLabel: String {
        let code = locale.language.languageCode?.identifier ?? "en"
        switch code {
        case "zh", "zh-Hans", "zh-Hant":
            return "ZH-CN"
        default:
            return "EN-US"
        }
    }
}

struct DataStreamRibbon: View {
    let languageLabel: String
    let themeLabel: String
    let modeLabel: String
    let hint: String

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let samples = makeSamples(t)

            HStack(spacing: 8) {
                Text("\(L10n.commonLanguage): \(languageLabel)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)

                Divider().frame(height: 14)

                Text("\(L10n.commonTheme): \(themeLabel)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)

                Divider().frame(height: 14)

                HStack(spacing: 6) {
                    ForEach(samples.indices, id: \.self) { index in
                        let sample = samples[index]
                        Capsule(style: .continuous)
                            .fill(sample.color.opacity(sample.opacity))
                            .frame(width: sample.width, height: 8)
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                            )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Divider().frame(height: 14)

                Text(modeLabel.uppercased())
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(TechPalette.cyan)

                Text(hint)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.12),
                                TechPalette.cyan.opacity(0.22),
                                Color.white.opacity(0.06)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        lineWidth: 1
                    )
            )
        }
    }

    private func makeSamples(_ t: TimeInterval) -> [RibbonSample] {
        let phases: [Double] = [0.0, 0.85, 1.5, 2.4, 3.15, 4.05, 5.0, 5.9]
        return phases.enumerated().map { index, phase in
            let value = (sin(t * 1.4 + phase) + 1) * 0.5
            let width = CGFloat(18 + value * 42)
            let colors: [Color] = [TechPalette.rose, TechPalette.amber, TechPalette.cyan, TechPalette.mint, TechPalette.lime]
            return RibbonSample(
                width: width,
                opacity: 0.26 + value * 0.58,
                color: colors[index % colors.count]
            )
        }
    }
}

private struct RibbonSample {
    let width: CGFloat
    let opacity: Double
    let color: Color
}

struct ScanlineOverlay: View {
    @State private var position: CGFloat = -1

    var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.clear,
                            TechPalette.cyan.opacity(0.16),
                            TechPalette.mint.opacity(0.18),
                            Color.clear
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 140)
                .blur(radius: 12)
                .offset(y: position * (height + 180))
                .blendMode(.screen)
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.linear(duration: 8).repeatForever(autoreverses: false)) {
                position = 1.1
            }
        }
    }
}

struct NoiseOverlay: View {
    var body: some View {
        Canvas { context, size in
            let rows = Int(size.height / 4)
            let cols = Int(size.width / 4)
            var seed: UInt64 = 0xA11CE

            func next() -> Double {
                seed = seed &* 6364136223846793005 &+ 1
                return Double((seed >> 33) % 1000) / 1000.0
            }

            for row in 0..<rows {
                for col in 0..<cols {
                    let value = next()
                    let alpha = value * 0.04
                    let rect = CGRect(x: CGFloat(col * 4), y: CGFloat(row * 4), width: 2, height: 2)
                    context.fill(Path(rect), with: .color(.white.opacity(alpha)))
                }
            }
        }
        .blendMode(.overlay)
        .allowsHitTesting(false)
        .opacity(0.55)
    }
}

struct ParticleFieldOverlay: View {
    @State private var phase: CGFloat = 0

    struct Particle: Identifiable {
        let id = UUID()
        let x: CGFloat
        let y: CGFloat
        let size: CGFloat
        let speed: CGFloat
        let opacity: Double
    }

    private let particles: [Particle] = [
        .init(x: 0.08, y: 0.18, size: 2, speed: 0.9, opacity: 0.5),
        .init(x: 0.18, y: 0.72, size: 3, speed: 0.7, opacity: 0.35),
        .init(x: 0.35, y: 0.26, size: 2, speed: 1.1, opacity: 0.42),
        .init(x: 0.48, y: 0.78, size: 4, speed: 0.5, opacity: 0.28),
        .init(x: 0.62, y: 0.22, size: 2, speed: 0.8, opacity: 0.4),
        .init(x: 0.76, y: 0.63, size: 3, speed: 1.0, opacity: 0.32),
        .init(x: 0.88, y: 0.34, size: 2, speed: 0.6, opacity: 0.45)
    ]

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                ForEach(particles) { particle in
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    TechPalette.cyan.opacity(particle.opacity),
                                    TechPalette.mint.opacity(particle.opacity * 0.6),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 18
                            )
                        )
                        .frame(width: particle.size * 12, height: particle.size * 12)
                        .position(
                            x: proxy.size.width * particle.x + sin(phase * particle.speed + particle.x * 8) * 14,
                            y: proxy.size.height * particle.y + cos(phase * particle.speed + particle.y * 10) * 12
                        )
                        .blur(radius: 1.2)
                }
            }
            .compositingGroup()
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.linear(duration: 10).repeatForever(autoreverses: false)) {
                phase = .pi * 2
            }
        }
    }
}

struct LiveWaveformStrip: View {
    let level: Float
    let active: Bool

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<28, id: \.self) { index in
                Capsule()
                    .fill(barColor(for: index))
                    .frame(width: 4, height: barHeight(for: index))
                    .shadow(color: barColor(for: index).opacity(active ? 0.45 : 0.0), radius: active ? 4 : 0)
                    .animation(.easeOut(duration: 0.12), value: level)
            }
        }
        .frame(height: 78)
        .frame(maxWidth: .infinity)
    }

    private func barHeight(for index: Int) -> CGFloat {
        let base: CGFloat = active ? 10 : 6
        guard active else { return base }
        let center = 13.5
        let distance = abs(Double(index) - center) / center
        let falloff = 1 - distance * 0.78
        return base + CGFloat(level) * 56 * falloff
    }

    private func barColor(for index: Int) -> Color {
        guard active else { return Color.white.opacity(0.16) }
        let center = 13.5
        let distance = abs(Double(index) - center) / center
        let blend = 1 - min(max(distance, 0), 1)
        if blend > 0.72 { return TechPalette.mint }
        if blend > 0.42 { return TechPalette.cyan }
        return TechPalette.rose
    }
}

struct NeonButtonStyle: ButtonStyle {
    let tint: Color
    let highlighted: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .background(
                LinearGradient(
                    colors: [
                        tint.opacity(highlighted ? 1.0 : 0.92),
                        tint.opacity(0.72)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.22), lineWidth: 1)
            )
            .shadow(color: tint.opacity(configuration.isPressed ? 0.22 : 0.42), radius: 16, y: 8)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
    }
}

struct GhostButtonStyle: ButtonStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(.primary)
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(
                Capsule(style: .continuous)
                    .fill(.thinMaterial)
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(tint.opacity(0.18), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
    }
}
