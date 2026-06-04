//
//  SpeechToTextApp.swift
//  SpeechToText
//
//  Created by Penguin on 2026/6/4.
//

import SwiftUI

@main
struct SpeechToTextApp: App {
    @StateObject private var transcriber = SpeechTranscriber()

    var body: some Scene {
        WindowGroup {
            RootView()
                .onAppear {
                    AppCoordinator.shared.configure(with: transcriber)
                }
        }
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) { }

            CommandMenu("转写") {
                Button(transcriber.isRecording ? "停止录音" : "开始录音") {
                    Task { @MainActor in
                        await transcriber.toggleRecording()
                    }
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])

                Button("复制转写") {
                    transcriber.copyTranscriptToPasteboard()
                }
                .keyboardShortcut("c", modifiers: [.command, .shift])
                .disabled(!transcriber.hasTranscript)

                Button("清空转写") {
                    transcriber.clearTranscript()
                }
                .keyboardShortcut("k", modifiers: [.command, .shift])
                .disabled(!transcriber.hasTranscript)

                Button("打开保存位置") {
                    transcriber.openLastSavedLocation()
                }
                .keyboardShortcut("o", modifiers: [.command, .shift])
                .disabled(transcriber.lastSavedTranscriptURL == nil)
            }
        }
    }
}
