//
//  L10n.swift
//  SpeechToText
//
//  Centralized localization accessors.
//

import Foundation

enum L10n {
    static var appTitle: String { String(localized: "root.app_title") }
    static var appSubtitle: String { String(localized: "root.app_subtitle") }
    static var realtimeEyebrow: String { String(localized: "realtime.eyebrow") }
    static var realtimeTitle: String { String(localized: "realtime.title") }
    static var realtimeSubtitle: String { String(localized: "realtime.subtitle") }
    static var realtimeStreamTitle: String { String(localized: "realtime.stream.title") }
    static var pttEyebrow: String { String(localized: "ptt.eyebrow") }
    static var pttTitle: String { String(localized: "ptt.title") }
    static var pttSubtitle: String { String(localized: "ptt.subtitle") }
    static var commonClear: String { String(localized: "common.clear") }
    static var commonCopy: String { String(localized: "common.copy") }
    static var commonSave: String { String(localized: "common.save") }
    static var commonStartRecording: String { String(localized: "common.start_recording") }
    static var commonStopRecording: String { String(localized: "common.stop_recording") }
    static var commonRealtime: String { String(localized: "common.realtime") }
    static var commonPushToTalk: String { String(localized: "common.push_to_talk") }
    static var commonLanguage: String { String(localized: "common.language") }
    static var commonTheme: String { String(localized: "common.theme") }
    static var commonAuto: String { String(localized: "common.auto") }
    static var commonDark: String { String(localized: "common.dark") }
    static var commonLight: String { String(localized: "common.light") }
    static var commonStandby: String { String(localized: "common.standby") }
    static var commonLive: String { String(localized: "common.live") }
    static var commonIdle: String { String(localized: "common.idle") }
    static var commonInputLocked: String { String(localized: "common.input_locked") }
    static var commonSignalStream: String { String(localized: "common.signal_stream") }
    static var commonVoiceSpectrum: String { String(localized: "common.voice_spectrum") }
    static var commonEverySegment: String { String(localized: "common.every_segment") }
    static var commonSavedTo: String { String(localized: "common.saved_to") }
    static var commonCopied: String { String(localized: "common.copied") }
    static var commonWaiting: String { String(localized: "common.waiting") }
    static var commonMicReady: String { String(localized: "common.mic_ready") }
    static var commonMicListening: String { String(localized: "common.mic_listening") }
    static var rootConsoleHintStreaming: String { String(localized: "root.console_hint_streaming") }
    static var rootConsoleHintBursts: String { String(localized: "root.console_hint_bursts") }
    static var statusReady: String { String(localized: "status.ready") }
    static var statusRequestingPermission: String { String(localized: "status.requesting_permission") }
    static var statusRecording: String { String(localized: "status.recording") }
    static var statusTranscribing: String { String(localized: "status.transcribing") }
    static var statusSaving: String { String(localized: "status.saving") }
    static var statusRecognizing: String { String(localized: "status.recognizing") }
    static var statusStopped: String { String(localized: "status.stopped") }
    static var statusCopied: String { String(localized: "status.copied") }
    static var statusSaveSucceeded: String { String(localized: "status.save_succeeded") }
    static var statusSaveFailedFormat: String { String(localized: "status.save_failed_format") }
    static var statusPTTIdle: String { String(localized: "status.ptt_idle") }
    static var statusPTTRequestingPermission: String { String(localized: "status.ptt_requesting_permission") }
    static var statusPTTRecording: String { String(localized: "status.ptt_recording") }
    static var statusPTTRecognizing: String { String(localized: "status.ptt_recognizing") }
    static var statusPTTDone: String { String(localized: "status.ptt_done") }
    static var statusPTTCopied: String { String(localized: "status.ptt_copied") }
    static var statusPTTErrorFormat: String { String(localized: "status.ptt_error_format") }
    static var permissionMicrophoneDenied: String { String(localized: "permission.microphone_denied") }
    static var permissionSpeechDenied: String { String(localized: "permission.speech_denied") }
    static var permissionRecognizerUnavailable: String { String(localized: "permission.recognizer_unavailable") }
    static var errorRecordingFailed: String { String(localized: "error.recording_failed") }
    static var errorMissingRecordingURL: String { String(localized: "error.missing_recording_url") }
    static var errorEmptyTranscript: String { String(localized: "error.empty_transcript") }
    static var errorTranscriptionFailed: String { String(localized: "error.transcription_failed") }
    static var errorRecognitionFailed: String { String(localized: "error.recognition_failed") }
    static var errorEmptyResult: String { String(localized: "error.empty_result") }
    static var errorDictationDisabled: String { String(localized: "error.dictation_disabled") }

    static func themeLabel(isDark: Bool) -> String {
        isDark ? commonDark : commonLight
    }

    static func savedTo(_ filename: String) -> String {
        String(format: String(localized: "common.saved_to_format"), filename)
    }
}
