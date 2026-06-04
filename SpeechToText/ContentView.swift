//
//  ContentView.swift
//  SpeechToText
//
//  Realtime transcription workspace.
//

import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: SpeechRecognitionViewModel

    init(viewModel: SpeechRecognitionViewModel) {
        self.viewModel = viewModel
    }

    var body: some View {
        VStack(spacing: ConsoleLayout.sectionSpacing) {
            CompactStatsView(items: statsItems)

            TimelineView(.animation) { context in
                TranscriptEditorView(
                    text: $viewModel.transcribedText,
                    placeholderTitle: String(localized: "realtime.placeholder.title"),
                    placeholderSubtitle: String(localized: "realtime.placeholder.subtitle"),
                    statusLabel: viewModel.status.displayText,
                    statusTint: viewModel.status.indicatorColor,
                    signalLevel: realtimeLevel(at: context.date),
                    signalActive: viewModel.isRecording,
                    minHeight: 360
                )
            }

            BottomActionBarView(
                primaryTitle: viewModel.isRecording ? L10n.commonStopRecording : L10n.commonStartRecording,
                primarySystemImage: viewModel.isRecording ? "stop.fill" : "mic.fill",
                primaryTint: viewModel.isRecording ? TechPalette.rose : TechPalette.cyan,
                isPrimaryHighlighted: true,
                onPrimary: viewModel.toggleRecording,
                onClear: viewModel.clearText,
                onCopy: viewModel.copyText,
                onSave: viewModel.saveText,
                isClearDisabled: viewModel.isTextEmpty || viewModel.isRecording,
                isCopyDisabled: viewModel.isTextEmpty,
                isSaveDisabled: viewModel.isTextEmpty
            )

            StatusLineView(text: viewModel.status.displayText)
        }
        .padding(.vertical, 2)
    }

    private var statsItems: [CompactStatItem] {
        [
            .init(label: String(localized: "realtime.metric.characters"), value: "\(viewModel.characterCount)", systemImage: "text.alignleft", tint: TechPalette.cyan),
            .init(label: String(localized: "realtime.metric.words"), value: "\(viewModel.wordCount)", systemImage: "number", tint: TechPalette.mint),
            .init(label: String(localized: "realtime.metric.mode"), value: L10n.commonRealtime, systemImage: "waveform.badge.mic", tint: TechPalette.amber),
            .init(label: String(localized: "realtime.metric.latest_saved"), value: viewModel.lastSavedFilename, systemImage: "tray.and.arrow.down", tint: TechPalette.rose)
        ]
    }

    private func realtimeLevel(at date: Date) -> Float {
        let t = date.timeIntervalSinceReferenceDate
        let base = (sin(t * 2.2) + 1) * 0.12
        let shimmer = (sin(t * 5.8) + 1) * 0.05
        let boost: Double = viewModel.isRecording ? 0.24 : 0.08
        return Float(min(1.0, base + shimmer + boost))
    }
}

#Preview {
    ContentView(viewModel: SpeechRecognitionViewModel())
}
