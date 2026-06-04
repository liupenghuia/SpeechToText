//
//  RootView.swift
//  SpeechToText
//
//  Compact app shell for the two speech workspaces.
//

import SwiftUI

struct RootView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedMode = 0

    @StateObject private var realtimeViewModel = SpeechRecognitionViewModel()
    @StateObject private var pttViewModel = PushToTalkViewModel()

    var body: some View {
        ZStack {
            SciFiBackgroundView()

            VStack(spacing: ConsoleLayout.sectionSpacing) {
                AppToolbarView(
                    selectedMode: $selectedMode,
                    title: L10n.appTitle,
                    subtitle: L10n.appSubtitle,
                    statusLabel: activeStatusLabel,
                    statusTint: activeStatusTint,
                    statusPulsing: activeIsRecording,
                    languageLabel: languageLabel
                )

                Group {
                    if selectedMode == 0 {
                        ContentView(viewModel: realtimeViewModel)
                    } else {
                        PushToTalkView(viewModel: pttViewModel)
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.985)))
            }
            .padding(ConsoleLayout.pagePadding)
        }
        .frame(minWidth: 980, minHeight: 760)
        .animation(.easeInOut(duration: 0.18), value: selectedMode)
    }

    private var activeStatusLabel: String {
        selectedMode == 0 ? realtimeViewModel.status.displayText : pttViewModel.status.displayText
    }

    private var activeStatusTint: Color {
        selectedMode == 0 ? realtimeViewModel.status.indicatorColor : pttViewModel.status.indicatorColor
    }

    private var activeIsRecording: Bool {
        selectedMode == 0 ? realtimeViewModel.isRecording : pttViewModel.isRecording
    }

    private var languageLabel: String {
        let code = Locale.current.language.languageCode?.identifier ?? "en"
        return code.hasPrefix("zh") ? "中文" : "EN"
    }
}

#Preview {
    RootView()
}
