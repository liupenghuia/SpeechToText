//
//  PushToTalkViewModel.swift
//  SpeechToText
//
//  「按住说话」模块的 ViewModel（独立于现有 SpeechRecognitionViewModel）。
//

import Foundation
import SwiftUI
import AppKit
import Combine

/// 「按住说话」模块状态。
enum PushToTalkStatus: Equatable {
    case idle              // 空闲，等待按住
    case requestingPermission
    case recording         // 正在录音（按住中）
    case recognizing       // 松开后，正在识别
    case done              // 一段识别完成
    case copied
    case error(String)

    var displayText: String {
        switch self {
        case .idle:                 return L10n.statusPTTIdle
        case .requestingPermission: return L10n.statusPTTRequestingPermission
        case .recording:            return L10n.statusPTTRecording
        case .recognizing:          return L10n.statusPTTRecognizing
        case .done:                 return L10n.statusPTTDone
        case .copied:               return L10n.statusPTTCopied
        case .error(let msg):       return String(format: L10n.statusPTTErrorFormat, msg)
        }
    }

    var indicatorColor: Color {
        switch self {
        case .recording:          return .red
        case .recognizing:        return .orange
        case .done, .copied:      return .green
        case .error:              return .orange
        default:                  return .secondary
        }
    }
}

@MainActor
final class PushToTalkViewModel: ObservableObject {

    // MARK: - 可观察状态

    /// 已识别文本（多段累积，可编辑）。
    @Published var transcribedText: String = ""
    /// 当前模块状态。
    @Published var status: PushToTalkStatus = .idle
    /// 是否正在录音（按住中）。
    @Published var isRecording: Bool = false
    /// 当前录音电平 0...1，用于声波动画。
    @Published var audioLevel: Float = 0
    @Published private(set) var lastSavedTranscriptURL: URL?

    // MARK: - 依赖

    private let service = PushToTalkService()
    /// 权限是否已获授权，避免每次按住都重复申请。
    private var permissionGranted = false

    var isTextEmpty: Bool {
        transcribedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var lastSavedFilename: String {
        lastSavedTranscriptURL?.lastPathComponent ?? "—"
    }

    init() {
        bindCallbacks()
    }

    private func bindCallbacks() {
        service.onAudioLevel = { [weak self] level in
            self?.audioLevel = level
        }

        service.onRecognized = { [weak self] text in
            guard let self else { return }
            // 追加到已有文本后面，每段一行。
            if self.transcribedText.isEmpty {
                self.transcribedText = text
            } else {
                self.transcribedText += "\n" + text
            }
            self.status = .done
        }

        service.onError = { [weak self] error in
            guard let self else { return }
            self.isRecording = false
            self.audioLevel = 0
            self.status = .error(error.localizedDescription)
        }
    }

    // MARK: - 按住 / 松开

    /// 按下按钮：申请权限（首次）后开始录音。
    func onPressDown() {
        // 重复保护。
        guard !isRecording else { return }

        if permissionGranted {
            beginRecording()
            return
        }

        status = .requestingPermission
        service.requestPermissions { [weak self] granted, error in
            guard let self else { return }
            if granted {
                self.permissionGranted = true
                self.beginRecording()
            } else {
                self.status = .error(error?.localizedDescription ?? L10n.permissionMicrophoneDenied)
            }
        }
    }

    /// 松开按钮：停止录音并识别。
    func onPressUp() {
        guard isRecording else { return }
        isRecording = false
        audioLevel = 0
        status = .recognizing
        service.stopRecordingAndRecognize()
    }

    private func beginRecording() {
        isRecording = true
        status = .recording
        service.startRecording()
    }

    // MARK: - 文本操作

    func clearText() {
        transcribedText = ""
        status = .idle
    }

    func copyText() {
        guard !isTextEmpty else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(transcribedText, forType: .string)
        status = .copied
    }

    func saveText() {
        guard !isTextEmpty else { return }
        FileSaveHelper.saveTextToFile(transcribedText) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let url):
                self.lastSavedTranscriptURL = url
                self.status = .done
            case .failure(let error):
                if case FileSaveHelper.SaveError.cancelled = error {
                    self.status = .idle
                } else {
                    self.status = .error(error.localizedDescription)
                }
            }
        }
    }
}
