//
//  RootView.swift
//  SpeechToText
//
//  AI console shell for the two speech workspaces.
//

import SwiftUI

struct RootView: View {
    @State private var selectedTab = 0

    var body: some View {
        ZStack {
            TechBackgroundView()
            NoiseOverlay()
                .opacity(0.35)
            ParticleFieldOverlay()
                .opacity(0.9)
            ScanlineOverlay()
                .opacity(0.55)

            VStack(spacing: 16) {
                ConsoleTopBar(
                    title: L10n.appTitle,
                    subtitle: L10n.appSubtitle,
                    modeLabel: selectedTab == 0 ? L10n.commonRealtime : L10n.commonPushToTalk,
                    modeHint: selectedTab == 0 ? L10n.rootConsoleHintStreaming : L10n.rootConsoleHintBursts
                )

                TabView(selection: $selectedTab) {
                    ContentView()
                        .tag(0)
                        .tabItem {
                            Label(L10n.commonRealtime, systemImage: "waveform.badge.mic")
                        }

                    PushToTalkView()
                        .tag(1)
                        .tabItem {
                            Label(L10n.commonPushToTalk, systemImage: "mic.circle")
                        }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(4)
            }
            .padding(18)
        }
        .frame(minWidth: 1040, minHeight: 820)
    }
}

#Preview {
    RootView()
}
