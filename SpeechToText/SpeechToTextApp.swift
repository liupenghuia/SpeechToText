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

            CommandMenu(String(localized: "menu.transcription")) {
                Button(transcriber.isRecording ? String(localized: "menu.stop_recording") : String(localized: "menu.start_recording")) {
                    Task { @MainActor in
                        await transcriber.toggleRecording()
                    }
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])

                Button(String(localized: "menu.copy_transcript")) {
                    transcriber.copyTranscriptToPasteboard()
                }
                .keyboardShortcut("c", modifiers: [.command, .shift])
                .disabled(!transcriber.hasTranscript)

                Button(String(localized: "menu.clear_transcript")) {
                    transcriber.clearTranscript()
                }
                .keyboardShortcut("k", modifiers: [.command, .shift])
                .disabled(!transcriber.hasTranscript)

                Button(String(localized: "menu.open_save_location")) {
                    transcriber.openLastSavedLocation()
                }
                .keyboardShortcut("o", modifiers: [.command, .shift])
                .disabled(transcriber.lastSavedTranscriptURL == nil)
            }
        }
    }
}
