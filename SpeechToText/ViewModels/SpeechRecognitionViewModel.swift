//
//  SpeechRecognitionViewModel.swift
//  SpeechToText
//
//  MVVM 中的 ViewModel：
//    - 持有识别服务（Service），并把它的回调转换成可被 SwiftUI 观察的状态。
//    - 管理 UI 状态机（准备就绪 / 录音中 / 已停止 ...）。
//    - 对外暴露 startRecording / stopRecording / clear / copy / save 等动作。
//

import Foundation
import SwiftUI
import AppKit
import Combine

/// App 当前所处的状态，用于状态栏文案与按钮样式。
enum AppStatus: Equatable {
    case ready              // 准备就绪
    case requestingPermission // 正在请求权限
    case recording          // 正在录音
    case recognizing        // 正在识别（已收到部分结果）
    case stopped            // 已停止
    case copied             // 已复制
    case saveSucceeded      // 保存成功
    case saveFailed(String) // 保存失败（附原因）
    case permissionDenied(String) // 权限被拒绝（附原因）

    /// 状态栏展示文案。
    var displayText: String {
        switch self {
        case .ready:                  return L10n.statusReady
        case .requestingPermission:   return L10n.statusRequestingPermission
        case .recording:              return L10n.statusRecording
        case .recognizing:            return L10n.statusRecognizing
        case .stopped:                return L10n.statusStopped
        case .copied:                 return L10n.statusCopied
        case .saveSucceeded:          return L10n.statusSaveSucceeded
        case .saveFailed(let msg):    return String(format: L10n.statusSaveFailedFormat, msg)
        case .permissionDenied(let msg): return msg
        }
    }

    /// 状态指示色，便于 UI 直观反馈。
    var indicatorColor: Color {
        switch self {
        case .recording, .recognizing: return .red
        case .saveSucceeded, .copied:  return .green
        case .saveFailed, .permissionDenied: return .orange
        default:                       return .secondary
        }
    }
}

@MainActor
final class SpeechRecognitionViewModel: ObservableObject {

    // MARK: - 可观察状态

    /// 识别 / 编辑文本。与文本框双向绑定，用户可手动修改。
    @Published var transcribedText: String = ""

    /// 当前应用状态。
    @Published var status: AppStatus = .ready

    /// 是否正在录音（驱动按钮样式与禁用逻辑）。
    @Published var isRecording: Bool = false

    /// 最近一次保存的文件位置。
    @Published private(set) var lastSavedTranscriptURL: URL?

    // MARK: - 依赖

    private let service = SpeechRecognitionService()

    /// 记录开始录音那一刻已有的文本，便于在已有文本后面追加识别结果。
    private var textBeforeRecording: String = ""

    // MARK: - 计算属性（供视图判断按钮可用性）

    /// 文本为空时，复制 / 保存 / 清空按钮应禁用。
    var isTextEmpty: Bool {
        transcribedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var characterCount: Int {
        transcribedText.count
    }

    var wordCount: Int {
        transcribedText
            .split { $0.isWhitespace || $0.isNewline }
            .count
    }

    var recordingIndicatorTitle: String {
        isRecording ? L10n.commonMicListening : L10n.commonMicReady
    }

    var lastSavedFilename: String {
        lastSavedTranscriptURL?.lastPathComponent ?? "—"
    }

    // MARK: - 初始化

    init() {
        bindServiceCallbacks()
    }

    /// 绑定 Service 的回调到 ViewModel 状态。
    private func bindServiceCallbacks() {
        // 识别文本更新：拼接到录音前文本后面。
        service.onTextUpdate = { [weak self] text in
            guard let self else { return }
            // 收到结果即进入「正在识别」状态。
            if self.isRecording {
                self.status = .recognizing
            }
            if self.textBeforeRecording.isEmpty {
                self.transcribedText = text
            } else {
                // 录音前已有文本与新识别文本之间，按语境用标点衔接：
                // 前文末尾若无标点则补句号收束，再接新内容。
                self.transcribedText = Self.joinWithPunctuation(self.textBeforeRecording, text)
            }
        }

        // 识别结束。
        service.onFinish = { [weak self] _ in
            guard let self else { return }
            if self.isRecording {
                self.isRecording = false
                self.status = .stopped
            }
        }

        // 出错。
        service.onError = { [weak self] error in
            guard let self else { return }
            self.isRecording = false
            switch error {
            case .speechPermissionDenied, .microphonePermissionDenied:
                self.status = .permissionDenied(error.localizedDescription)
            case .dictationDisabled:
                // 听写未开启：复用橙色提示样式，引导用户去系统设置开启。
                self.status = .permissionDenied(error.localizedDescription)
            default:
                self.status = .permissionDenied(error.localizedDescription)
            }
        }
    }

    // MARK: - 录音控制

    /// 切换录音状态（开始 / 停止）。供单一按钮调用。
    func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    /// 开始录音。先请求权限，授权后再启动识别。
    func startRecording() {
        // 重复点击保护。
        guard !isRecording else { return }

        status = .requestingPermission

        service.requestPermissions { [weak self] granted, error in
            guard let self else { return }

            guard granted else {
                let message = error?.localizedDescription ?? L10n.permissionMicrophoneDenied
                self.status = .permissionDenied(message)
                return
            }

            // 记录已有文本，作为本次识别的前缀。
            self.textBeforeRecording = self.transcribedText
            self.isRecording = true
            self.status = .recording
            self.service.start()
        }
    }

    /// 停止录音。
    func stopRecording() {
        // 重复点击保护。
        guard isRecording else { return }
        service.stop()
        // isRecording / status 由 onFinish 回调统一更新，
        // 这里立即置为 stopped 以获得更快的 UI 反馈。
        isRecording = false
        status = .stopped
    }

    // MARK: - 文本操作

    /// 清空文本。
    func clearText() {
        transcribedText = ""
        textBeforeRecording = ""
        lastSavedTranscriptURL = nil
        status = .ready
    }

    /// 复制全部文本到系统剪贴板。
    func copyText() {
        guard !isTextEmpty else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(transcribedText, forType: .string)
        status = .copied
    }

    /// 通过 NSSavePanel 保存为 .txt 文件。
    func saveText() {
        guard !isTextEmpty else { return }
        FileSaveHelper.saveTextToFile(transcribedText) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let url):
                self.lastSavedTranscriptURL = url
                self.status = .saveSucceeded
                NSLog("文本已保存到：%@", url.path)
            case .failure(let error):
                // 用户主动取消保存面板时不视为错误。
                if case FileSaveHelper.SaveError.cancelled = error {
                    self.status = .ready
                } else {
                    self.status = .saveFailed(error.localizedDescription)
                }
            }
        }
    }

    // MARK: - 标点拼接工具

    /// 句末标点集合（中英文）。
    private static let sentenceEnders: Set<Character> = [
        "，", "。", "！", "？", "、", "；", "：",
        ",", ".", "!", "?", ";", ":"
    ]

    /// 把新内容拼接到前文后面：前文末尾若已有标点则直接相连，
    /// 否则补句号收束（用于「录音前已有文本」与「新一段识别」之间的边界）。
    static func joinWithPunctuation(_ head: String, _ tail: String) -> String {
        let left = head.trimmingCharacters(in: .whitespacesAndNewlines)
        let right = tail.trimmingCharacters(in: .whitespacesAndNewlines)
        if left.isEmpty { return right }
        if right.isEmpty { return left }
        if let last = left.last, sentenceEnders.contains(last) {
            return left + right
        }
        return left + "。" + right
    }
}
