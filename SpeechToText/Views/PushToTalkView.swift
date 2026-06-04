//
//  PushToTalkView.swift
//  SpeechToText
//
//  Hold-to-talk surface with stronger visual drama.
//

import SwiftUI

struct PushToTalkView: View {
    @StateObject private var viewModel = PushToTalkViewModel()
    @State private var isPressing = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                transcriptSection
                waveformSection
                pushButton
                bottomButtons
            }
            .padding(24)
        }
        .scrollIndicators(.hidden)
        .background(Color.clear)
    }

    private var header: some View {
        TechSectionHeader(
            eyebrow: L10n.pttEyebrow,
            title: L10n.pttTitle,
            subtitle: L10n.pttSubtitle
        )
    }

    private var transcriptSection: some View {
        TechPanel {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    StatusChip(label: viewModel.status.displayText, tint: viewModel.status.indicatorColor, pulsing: viewModel.isRecording)
                    Spacer()
                    Text(L10n.commonEverySegment)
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
                        .frame(minHeight: 240)
                        .background(Color.clear)

                    if viewModel.transcribedText.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(String(localized: "ptt.placeholder.title"))
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(String(localized: "ptt.placeholder.subtitle"))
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

    private var waveformSection: some View {
        TechPanel(cornerRadius: 24) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(L10n.commonVoiceSpectrum)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(viewModel.isRecording ? L10n.commonLive : L10n.commonIdle)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(viewModel.isRecording ? TechPalette.mint : .secondary)
                }

                LiveWaveformStrip(level: viewModel.audioLevel, active: viewModel.isRecording)
            }
        }
    }

    private var pushButton: some View {
        TechPanel(cornerRadius: 32) {
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(TechPalette.cyan.opacity(viewModel.isRecording ? 0.72 : 0.22), lineWidth: 2)
                        .frame(width: 188, height: 188)
                        .scaleEffect(viewModel.isRecording ? 1.16 : 0.92)
                        .opacity(viewModel.isRecording ? 1.0 : 0.62)

                    Circle()
                        .stroke(TechPalette.mint.opacity(viewModel.isRecording ? 0.44 : 0.12), lineWidth: 1)
                        .frame(width: 140, height: 140)
                        .scaleEffect(viewModel.isRecording ? 1.06 : 0.96)

                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    viewModel.isRecording ? TechPalette.rose : TechPalette.cyan,
                                    viewModel.isRecording ? TechPalette.amber : TechPalette.mint
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 108, height: 108)
                        .shadow(color: (viewModel.isRecording ? TechPalette.rose : TechPalette.cyan).opacity(0.45),
                                radius: viewModel.isRecording ? 24 : 14, y: 10)

                    Image(systemName: viewModel.isRecording ? "waveform" : "mic.fill")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .scaleEffect(viewModel.isRecording ? 1.05 : 1.0)
                .animation(.spring(response: 0.34, dampingFraction: 0.72), value: viewModel.isRecording)
                .contentShape(Circle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in
                            if !isPressing {
                                isPressing = true
                                viewModel.onPressDown()
                            }
                        }
                        .onEnded { _ in
                            isPressing = false
                            viewModel.onPressUp()
                        }
                )
                .help("按住说话，松开转文字")

                VStack(spacing: 6) {
                    Text(viewModel.isRecording ? String(localized: "ptt.release_to_stop") : String(localized: "ptt.hold_to_start"))
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.primary)

                    Text(String(localized: "ptt.caption"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
        }
    }

    private var bottomButtons: some View {
        TechPanel(cornerRadius: 24) {
            HStack(spacing: 12) {
                Button(action: viewModel.clearText) {
                    Label(L10n.commonClear, systemImage: "trash")
                }
                .buttonStyle(GhostButtonStyle(tint: TechPalette.amber))
                .disabled(viewModel.isTextEmpty || viewModel.isRecording)

                Spacer()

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
    PushToTalkView()
}
