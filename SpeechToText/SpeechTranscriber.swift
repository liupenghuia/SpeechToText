import AppKit
import AVFoundation
import Combine
import Foundation
import Speech

enum TranscriptionPhase: Equatable {
    case idle
    case requestingPermission
    case recording
    case transcribing
    case saving
    case failed(String)

    var isRecording: Bool {
        switch self {
        case .recording, .transcribing, .saving:
            return true
        case .idle, .requestingPermission, .failed:
            return false
        }
    }

    var statusMessage: String {
        switch self {
        case .idle:
            return L10n.statusReady
        case .requestingPermission:
            return L10n.statusRequestingPermission
        case .recording:
            return L10n.statusRecording
        case .transcribing:
            return L10n.statusTranscribing
        case .saving:
            return L10n.statusSaving
        case .failed(let message):
            return message
        }
    }

    var errorMessage: String? {
        if case let .failed(message) = self {
            return message
        }
        return nil
    }
}

enum SpeechTranscriberError: LocalizedError {
    case recognizerUnavailable
    case permissionDenied(String)
    case recordingFailed
    case missingRecordingURL
    case emptyTranscript

    var errorDescription: String? {
        switch self {
        case .recognizerUnavailable:
            return SpeechPermissionMessages.recognizerUnavailable
        case .permissionDenied(let message):
            return message
        case .recordingFailed:
            return L10n.errorRecordingFailed
        case .missingRecordingURL:
            return L10n.errorMissingRecordingURL
        case .emptyTranscript:
            return L10n.errorEmptyTranscript
        }
    }
}

protocol AuthorizationService: Sendable {
    func requestMicrophoneAccess() async -> Bool
    func requestSpeechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus
}

final class DefaultAuthorizationService: AuthorizationService, @unchecked Sendable {
    func requestMicrophoneAccess() async -> Bool {
        await SpeechPermissionHelper.requestMicrophoneAccess()
    }

    func requestSpeechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await SpeechPermissionHelper.requestSpeechAuthorization()
    }
}

protocol AudioRecordingService: Sendable {
    var isRecording: Bool { get }
    func startRecording(to url: URL) throws
    func stopRecording()
}

final class DefaultAudioRecordingService: NSObject, AudioRecordingService, @unchecked Sendable {
    private var recorder: AVAudioRecorder?

    var isRecording: Bool {
        recorder?.isRecording ?? false
    }

    func startRecording(to url: URL) throws {
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        let recorder = try AVAudioRecorder(url: url, settings: settings)
        recorder.isMeteringEnabled = true
        recorder.prepareToRecord()

        guard recorder.record() else {
            throw SpeechTranscriberError.recordingFailed
        }

        self.recorder = recorder
    }

    func stopRecording() {
        recorder?.stop()
        recorder = nil
    }
}

protocol RecordedFileSpeechRecognitionService: Sendable {
    func transcribeRecordedFile(at url: URL) async throws -> String
}

final class DefaultRecordedFileSpeechRecognitionService: RecordedFileSpeechRecognitionService, @unchecked Sendable {
    private let locale: Locale
    private let textFormatter = TranscriptTextFormatter()

    init(locale: Locale = .current) {
        self.locale = locale
    }

    func transcribeRecordedFile(at url: URL) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            guard let recognizer = SFSpeechRecognizer(locale: locale) else {
                continuation.resume(throwing: SpeechTranscriberError.recognizerUnavailable)
                return
            }

            let request = SFSpeechURLRecognitionRequest(url: url)
            request.shouldReportPartialResults = false
            let formatter = textFormatter

            let completionLock = NSLock()
            var completed = false

            func finish(_ result: Result<String, Error>) {
                completionLock.lock()
                defer { completionLock.unlock() }
                guard !completed else { return }
                completed = true
                switch result {
                case let .success(text):
                    continuation.resume(returning: text)
                case let .failure(error):
                    continuation.resume(throwing: error)
                }
            }

            _ = recognizer.recognitionTask(with: request) { result, error in
                if let error {
                    finish(.failure(error))
                    return
                }

                guard let result, result.isFinal else {
                    return
                }

                finish(.success(formatter.normalize(result.bestTranscription.formattedString)))
            }
        }
    }
}

protocol TranscriptPersistenceService: Sendable {
    func makeRecordingURL() throws -> URL
    func save(transcript: String, audioURL: URL?) throws -> URL
    func copyToPasteboard(_ text: String)
}

final class DefaultTranscriptPersistenceService: TranscriptPersistenceService, @unchecked Sendable {
    private let fileManager: FileManager
    private let textFormatter = TranscriptTextFormatter()

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    func makeRecordingURL() throws -> URL {
        let directory = try applicationSupportDirectory()
            .appendingPathComponent("SpeechToText", isDirectory: true)

        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)

        return directory.appendingPathComponent("recording-\(timestampString()).m4a")
    }

    func save(transcript: String, audioURL: URL?) throws -> URL {
        let directory = try applicationSupportDirectory()
            .appendingPathComponent("SpeechToText", isDirectory: true)
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)

        let outputURL = directory.appendingPathComponent("transcript-\(timestampString()).txt")
        let normalizedTranscript = textFormatter.normalize(transcript)
        guard !normalizedTranscript.isEmpty else {
            throw SpeechTranscriberError.emptyTranscript
        }

        try normalizedTranscript.write(to: outputURL, atomically: true, encoding: .utf8)
        _ = audioURL
        return outputURL
    }

    func copyToPasteboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }

    private func applicationSupportDirectory() throws -> URL {
        try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
    }

    private func timestampString() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter.string(from: Date())
    }
}

@MainActor
final class SpeechTranscriber: ObservableObject {
    @Published private(set) var transcript = ""
    @Published private(set) var phase: TranscriptionPhase = .idle
    @Published private(set) var savedFileMessage = ""
    @Published private(set) var recordedAudioURL: URL?
    @Published private(set) var lastSavedTranscriptURL: URL?

    private let authorizationService: AuthorizationService
    private let audioRecordingService: AudioRecordingService
    private let speechRecognitionService: RecordedFileSpeechRecognitionService
    private let transcriptPersistenceService: TranscriptPersistenceService
    private let textFormatter = TranscriptTextFormatter()

    convenience init() {
        self.init(
            authorizationService: DefaultAuthorizationService(),
            audioRecordingService: DefaultAudioRecordingService(),
            speechRecognitionService: DefaultRecordedFileSpeechRecognitionService(),
            transcriptPersistenceService: DefaultTranscriptPersistenceService()
        )
    }

    init(
        authorizationService: AuthorizationService,
        audioRecordingService: AudioRecordingService,
        speechRecognitionService: RecordedFileSpeechRecognitionService,
        transcriptPersistenceService: TranscriptPersistenceService
    ) {
        self.authorizationService = authorizationService
        self.audioRecordingService = audioRecordingService
        self.speechRecognitionService = speechRecognitionService
        self.transcriptPersistenceService = transcriptPersistenceService
    }

    var isRecording: Bool {
        phase.isRecording
    }

    var statusMessage: String {
        phase.statusMessage
    }

    var errorMessage: String? {
        phase.errorMessage
    }

    var hasTranscript: Bool {
        !textFormatter.normalize(transcript).isEmpty
    }

    var characterCount: Int {
        transcript.count
    }

    var wordCount: Int {
        transcript
            .split { $0.isWhitespace || $0.isNewline }
            .count
    }

    var transcriptPreview: String {
        let trimmed = textFormatter.normalize(transcript)
        guard !trimmed.isEmpty else { return L10n.commonWaiting }
        return trimmed
    }

    var recordingIndicatorTitle: String {
        isRecording ? L10n.commonMicListening : L10n.commonMicReady
    }

    var lastSavedLocationDescription: String {
        guard let lastSavedTranscriptURL else { return "尚未保存" }
        return lastSavedTranscriptURL.deletingLastPathComponent().path
    }

    var lastSavedFilename: String {
        lastSavedTranscriptURL?.lastPathComponent ?? "无"
    }

    func toggleRecording() async {
        if isRecording {
            await stopTranscribing()
        } else {
            await startTranscribing()
        }
    }

    func clearTranscript() {
        transcript = ""
        savedFileMessage = ""
        phase = .idle
    }

    func copyTranscriptToPasteboard() {
        guard hasTranscript else { return }
        transcriptPersistenceService.copyToPasteboard(textFormatter.normalize(transcript))
        savedFileMessage = L10n.commonCopied
    }

    func openLastSavedLocation() {
        guard let lastSavedTranscriptURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([lastSavedTranscriptURL])
    }

    private func startTranscribing() async {
        phase = .requestingPermission

        let microphoneGranted = await authorizationService.requestMicrophoneAccess()
            guard microphoneGranted else {
            phase = .failed(SpeechTranscriberError.permissionDenied(SpeechPermissionMessages.microphoneDenied).localizedDescription)
            return
        }

        let speechStatus = await authorizationService.requestSpeechAuthorization()
        guard speechStatus == .authorized else {
            phase = .failed(SpeechTranscriberError.permissionDenied(SpeechPermissionMessages.speechDenied).localizedDescription)
            return
        }

        do {
            let url = try transcriptPersistenceService.makeRecordingURL()
            recordedAudioURL = url
            try audioRecordingService.startRecording(to: url)
            phase = .recording
            savedFileMessage = ""
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    private func stopTranscribing() async {
        phase = .transcribing
        audioRecordingService.stopRecording()

        guard let url = recordedAudioURL else {
            phase = .failed(SpeechTranscriberError.missingRecordingURL.localizedDescription)
            return
        }

        do {
            let formatter = textFormatter
            let recognizedText = try await speechRecognitionService.transcribeRecordedFile(at: url)
            transcript = formatter.normalize(recognizedText)
            guard !transcript.isEmpty else {
                phase = .failed(SpeechTranscriberError.emptyTranscript.localizedDescription)
                return
            }

            phase = .saving
            let savedURL = try transcriptPersistenceService.save(transcript: transcript, audioURL: url)
            lastSavedTranscriptURL = savedURL
            savedFileMessage = L10n.savedTo(savedURL.lastPathComponent)
            phase = .idle
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }
}
