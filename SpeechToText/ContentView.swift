//
//  ContentView.swift
//  SpeechToText
//
//  Realtime transcription surface.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = SpeechRecognitionViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                metricsRow
                liveWaveSection
                transcriptSection
                controlBar
            }
            .padding(24)
        }
        .scrollIndicators(.hidden)
        .background(Color.clear)
    }

    private var header: some View {
        TechSectionHeader(
            eyebrow: L10n.realtimeEyebrow,
            title: L10n.realtimeTitle,
            subtitle: L10n.realtimeSubtitle
        )
    }

    private var metricsRow: some View {
        HStack(spacing: 12) {
            MetricPill(label: String(localized: "realtime.metric.characters"), value: "\(viewModel.characterCount)", icon: "text.alignleft", tint: TechPalette.cyan)
            MetricPill(label: String(localized: "realtime.metric.words"), value: "\(viewModel.wordCount)", icon: "number", tint: TechPalette.mint)
            MetricPill(label: String(localized: "realtime.metric.latest_saved"), value: viewModel.lastSavedFilename, icon: "tray.and.arrow.down", tint: TechPalette.amber)
        }
    }

    private var liveWaveSection: some View {
        TechPanel(cornerRadius: 24) {
            TimelineView(.animation) { context in
                let level = realtimeLevel(at: context.date)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(L10n.realtimeStreamTitle)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        StatusChip(label: viewModel.status.displayText, tint: viewModel.status.indicatorColor, pulsing: viewModel.isRecording)
                    }

                    LiveWaveformStrip(level: level, active: true)

                    HStack {
                        Text(viewModel.recordingIndicatorTitle)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(viewModel.isRecording ? L10n.commonInputLocked : L10n.commonStandby)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(viewModel.isRecording ? TechPalette.mint : .secondary)
                    }
                }
            }
        }
    }

    private func realtimeLevel(at date: Date) -> Float {
        let t = date.timeIntervalSinceReferenceDate
        let base = (sin(t * 2.3) + 1) * 0.18
        let shimmer = (sin(t * 6.7) + 1) * 0.08
        let boost: Double = viewModel.isRecording ? 0.34 : 0.12
        return Float(min(1.0, base + shimmer + boost))
    }

    private var transcriptSection: some View {
        TechPanel {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center) {
                    StatusChip(label: viewModel.status.displayText, tint: viewModel.status.indicatorColor, pulsing: viewModel.isRecording)
                    Spacer()
                    Text(viewModel.recordingIndicatorTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                ZStack(alignment: .topLeading) {
                    TextEditor(text: $viewModel.transcribedText)
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundStyle(.primary)
                        .scrollContentBackground(.hidden)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 2)
                        .frame(minHeight: 380)
                        .background(Color.clear)

                    if viewModel.transcribedText.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(String(localized: "realtime.placeholder.title"))
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(String(localized: "realtime.placeholder.subtitle"))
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

    private var controlBar: some View {
        TechPanel(cornerRadius: 24) {
            HStack(spacing: 12) {
                Button(action: viewModel.toggleRecording) {
                    Label(
                        viewModel.isRecording ? L10n.commonStopRecording : L10n.commonStartRecording,
                        systemImage: viewModel.isRecording ? "stop.fill" : "mic.fill"
                    )
                    .frame(minWidth: 130)
                }
                .buttonStyle(NeonButtonStyle(tint: viewModel.isRecording ? TechPalette.rose : TechPalette.cyan, highlighted: true))
                .keyboardShortcut(.return, modifiers: [.command])

                Spacer(minLength: 0)

                Button(action: viewModel.clearText) {
                    Label(L10n.commonClear, systemImage: "trash")
                }
                .buttonStyle(GhostButtonStyle(tint: TechPalette.amber))
                .disabled(viewModel.isTextEmpty || viewModel.isRecording)

                Button(action: viewModel.copyText) {
                    Label(L10n.commonCopy, systemImage: "doc.on.doc")
                }
                .buttonStyle(GhostButtonStyle(tint: TechPalette.mint))
                .disabled(viewModel.isTextEmpty)

                Button(action: viewModel.saveText) {
                    Label(L10n.commonSave, systemImage: "square.and.arrow.down")
                }
                .buttonStyle(GhostButtonStyle(tint: TechPalette.cyan))
                .disabled(viewModel.isTextEmpty)
            }
        }
    }
}

#Preview {
    ContentView()
}
