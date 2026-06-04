//
//  SpeechHelpers.swift
//  SpeechToText
//
//  Shared permission and text-formatting helpers for speech features.
//

import AppKit
import AVFoundation
import Foundation
import Speech

enum SpeechPermissionMessages {
    static var microphoneDenied: String { L10n.permissionMicrophoneDenied }
    static var speechDenied: String { L10n.permissionSpeechDenied }
    static var recognizerUnavailable: String { L10n.permissionRecognizerUnavailable }
}

enum SpeechPermissionHelper {
    static func requestMicrophoneAccess() async -> Bool {
        await withCheckedContinuation { continuation in
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    static func requestSpeechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }
}

struct TranscriptTextFormatter {
    static let sentenceEnders = CharacterSet(charactersIn: "。！？.!?")

    func normalize(_ text: String) -> String {
        let collapsed = text
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return collapsed
    }

    func joinSegments(_ segments: [String]) -> String {
        let normalized = segments
            .map(normalize)
            .filter { !$0.isEmpty }

        guard !normalized.isEmpty else { return "" }

        var result = normalized[0]
        for segment in normalized.dropFirst() {
            if Self.endsWithSentencePunctuation(result) || Self.endsWithSentencePunctuation(segment) {
                result += "\n" + segment
            } else {
                result += " " + segment
            }
        }
        return result
    }

    private static func endsWithSentencePunctuation(_ text: String) -> Bool {
        guard let lastScalar = text.unicodeScalars.last else { return false }
        return sentenceEnders.contains(lastScalar)
    }
}
