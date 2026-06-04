//
//  PushToTalkView.swift
//  SpeechToText
//
//  Compact press-to-talk workspace.
//

import SwiftUI

struct PushToTalkView: View {
    @ObservedObject var viewModel: PushToTalkViewModel

    init(viewModel: PushToTalkViewModel) {
        self.viewModel = viewModel
    }

    var body: some View {
        VStack(spacing: ConsoleLayout.sectionSpacing) {
            CompactStatsView(items: statsItems)

            TranscriptEditorView(
                text: $viewModel.transcribedText,
                placeholderTitle: String(localized: "ptt.placeholder.title"),
                placeholderSubtitle: String(localized: "ptt.placeholder.subtitle"),
                statusLabel: viewModel.status.displayText,
                statusTint: viewModel.status.indicatorColor,
                signalLevel: viewModel.audioLevel,
                signalActive: viewModel.isRecording,
                minHeight: 260
            )

            TechPanel(cornerRadius: ConsoleLayout.mainCornerRadius) {
                VStack(spacing: 10) {
                    HoldToTalkButton(
                        isRecording: viewModel.isRecording,
                        level: viewModel.audioLevel,
                        onPressDown: viewModel.onPressDown,
                        onPressUp: viewModel.onPressUp
                    )

                    Text(viewModel.isRecording ? String(localized: "ptt.release_to_stop") : String(localized: "ptt.hold_to_start"))
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.primary)

                    Text(String(localized: "ptt.caption"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }

            HStack(spacing: 10) {
                SecondaryActionButton(
                    title: L10n.commonClear,
                    systemImage: "trash",
                    tint: TechPalette.amber,
                    action: viewModel.clearText
                )
                .disabled(viewModel.isTextEmpty || viewModel.isRecording)

                SecondaryActionButton(
                    title: L10n.commonCopy,
                    systemImage: "doc.on.doc",
                    tint: TechPalette.mint,
                    action: viewModel.copyText
                )
                .disabled(viewModel.isTextEmpty)

                SecondaryActionButton(
                    title: L10n.commonSave,
                    systemImage: "square.and.arrow.down",
                    tint: TechPalette.cyan,
                    action: viewModel.saveText
                )
                .disabled(viewModel.isTextEmpty)

                Spacer(minLength: 0)
            }

            StatusLineView(text: viewModel.status.displayText)
        }
        .padding(.vertical, 2)
    }

    private var statsItems: [CompactStatItem] {
        [
            .init(label: String(localized: "ptt.metric.characters"), value: "\(viewModel.transcribedText.count)", systemImage: "text.alignleft", tint: TechPalette.cyan),
            .init(label: String(localized: "ptt.metric.mode"), value: L10n.commonPushToTalk, systemImage: "mic.circle", tint: TechPalette.mint),
            .init(label: String(localized: "ptt.metric.state"), value: viewModel.isRecording ? L10n.commonLive : L10n.commonStandby, systemImage: "dot.radiowaves.left.and.right", tint: viewModel.isRecording ? TechPalette.rose : TechPalette.amber),
            .init(label: String(localized: "ptt.metric.latest_saved"), value: viewModel.lastSavedFilename, systemImage: "tray.and.arrow.down", tint: TechPalette.rose)
        ]
    }
}

#Preview {
    PushToTalkView(viewModel: PushToTalkViewModel())
}
