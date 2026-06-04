//
//  PushToTalkService.swift
//  SpeechToText
//
//  「按住说话」模块的核心服务（与现有实时转写 SpeechRecognitionService 完全独立）。
//
//  设计要点：
//    - 交互范式：按住按钮 → 录音；松开 → 整段识别并自动加标点。
//    - 录音：AVAudioRecorder 录成临时 .m4a 文件（沙盒临时目录可写）。
//    - 识别：松开后用 SFSpeechURLRecognitionRequest 对整段音频做一次性识别。
//      整段识别相比流式识别能看到完整句子上下文，配合 addsPunctuation
//      可把标点加在更合适的位置（macOS 13+ 支持 addsPunctuation）。
//    - 权限：复用与实时模块相同的麦克风 + 语音识别授权流程，但代码独立，互不影响。
//

import Foundation
import AVFoundation
import Speech

/// 「按住说话」过程中的错误类型。
enum PushToTalkError: LocalizedError {
    case speechPermissionDenied
    case microphonePermissionDenied
    case recognizerUnavailable
    case recordingFailed(String)
    case recognitionFailed(String)
    case emptyResult
    case dictationDisabled

    var errorDescription: String? {
        switch self {
        case .speechPermissionDenied:
            return "语音识别权限被拒绝，请在「系统设置 → 隐私与安全性 → 语音识别」中开启。"
        case .microphonePermissionDenied:
            return "麦克风权限被拒绝，请在「系统设置 → 隐私与安全性 → 麦克风」中开启。"
        case .recognizerUnavailable:
            return "当前语言的语音识别器不可用，请检查网络或系统语言设置。"
        case .recordingFailed(let msg):
            return "录音失败：\(msg)"
        case .recognitionFailed(let msg):
            return "识别失败：\(msg)"
        case .emptyResult:
            return "没有识别到语音内容，请靠近麦克风再试一次。"
        case .dictationDisabled:
            return "语音识别不可用：请先到「系统设置 → 键盘 → 听写」中开启「听写」功能（首次需下载语言模型）。"
        }
    }

    /// 判断底层 NSError 是否为「听写未开启」这一类系统错误。
    static func isDictationDisabled(_ error: Error) -> Bool {
        let nsError = error as NSError
        if nsError.domain == "kAFAssistantErrorDomain" { return true }
        let message = nsError.localizedDescription.lowercased()
        return message.contains("siri and dictation are disabled")
            || message.contains("dictation")
    }
}

/// 「按住说话」服务。所有对外回调都派发到主线程。
final class PushToTalkService {

    // MARK: - 对外回调

    /// 录音电平更新（0...1），可用于绘制声波动画。
    var onAudioLevel: ((Float) -> Void)?
    /// 识别完成，返回带标点的最终文本。
    var onRecognized: ((String) -> Void)?
    /// 出错回调。
    var onError: ((PushToTalkError) -> Void)?

    // MARK: - 私有属性

    private let recognizer: SFSpeechRecognizer?
    private var audioRecorder: AVAudioRecorder?

    /// 当前录音写入的临时文件 URL。
    private var recordingURL: URL?

    /// 录音电平采样定时器。
    private var levelTimer: DispatchSourceTimer?

    /// 是否正在录音，做按住/松开的状态保护。
    private(set) var isRecording = false

    // MARK: - 初始化

    init() {
        if let zh = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN")) {
            self.recognizer = zh
        } else {
            self.recognizer = SFSpeechRecognizer()
        }
    }

    // MARK: - 权限

    /// 请求麦克风 + 语音识别权限。
    func requestPermissions(completion: @escaping (_ granted: Bool, _ error: PushToTalkError?) -> Void) {
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            guard let self else { return }
            guard status == .authorized else {
                self.dispatchMain { completion(false, .speechPermissionDenied) }
                return
            }
            switch AVCaptureDevice.authorizationStatus(for: .audio) {
            case .authorized:
                self.dispatchMain { completion(true, nil) }
            case .notDetermined:
                AVCaptureDevice.requestAccess(for: .audio) { granted in
                    self.dispatchMain { completion(granted, granted ? nil : .microphonePermissionDenied) }
                }
            default:
                self.dispatchMain { completion(false, .microphonePermissionDenied) }
            }
        }
    }

    // MARK: - 录音控制

    /// 按下按钮：开始录音到临时文件。
    func startRecording() {
        // 重复保护。
        guard !isRecording else { return }

        guard let recognizer, recognizer.isAvailable else {
            onError?(.recognizerUnavailable)
            return
        }

        // 临时文件路径：沙盒临时目录可写，无需用户授权。
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ptt_\(UUID().uuidString).m4a")
        recordingURL = url

        // 录音参数：AAC / 16kHz 单声道，足够语音识别，文件也小。
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 16000.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            let recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder.isMeteringEnabled = true   // 开启电平计量，用于声波动画。
            guard recorder.record() else {
                onError?(.recordingFailed("无法开始录音，请检查麦克风设备。"))
                return
            }
            audioRecorder = recorder
            isRecording = true
            startLevelMonitoring()
        } catch {
            onError?(.recordingFailed(error.localizedDescription))
        }
    }

    /// 松开按钮：停止录音并对整段音频做识别。
    func stopRecordingAndRecognize() {
        // 未在录音则忽略（防止松开事件重复触发）。
        guard isRecording else { return }
        isRecording = false
        stopLevelMonitoring()

        audioRecorder?.stop()
        audioRecorder = nil

        guard let url = recordingURL else {
            onError?(.recordingFailed("录音文件不存在。"))
            return
        }

        recognizeFile(at: url)
    }

    /// 取消本次录音（例如按住后滑出取消区），不进行识别。
    func cancelRecording() {
        guard isRecording else { return }
        isRecording = false
        stopLevelMonitoring()
        audioRecorder?.stop()
        audioRecorder = nil
        if let url = recordingURL {
            try? FileManager.default.removeItem(at: url)
        }
        recordingURL = nil
    }

    // MARK: - 整段识别

    /// 对录制好的音频文件做一次性识别，并自动加标点。
    private func recognizeFile(at url: URL) {
        guard let recognizer, recognizer.isAvailable else {
            onError?(.recognizerUnavailable)
            cleanup(url)
            return
        }

        let request = SFSpeechURLRecognitionRequest(url: url)
        // 关键：整段识别 + 自动标点。macOS 13+ 支持。
        if #available(macOS 13.0, *) {
            request.addsPunctuation = true
        }
        // 优先本地识别（若支持），更快且保护隐私。
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }

        recognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }

            if let error {
                // 本地识别失败时，回退到在线识别再试一次。
                if PushToTalkError.isDictationDisabled(error) {
                    self.dispatchMain { self.onError?(.dictationDisabled) }
                } else {
                    self.dispatchMain { self.onError?(.recognitionFailed(error.localizedDescription)) }
                }
                self.cleanup(url)
                return
            }

            guard let result, result.isFinal else { return }

            let text = result.bestTranscription.formattedString
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if text.isEmpty {
                self.dispatchMain { self.onError?(.emptyResult) }
            } else {
                self.dispatchMain { self.onRecognized?(text) }
            }
            self.cleanup(url)
        }
    }

    /// 删除临时音频文件。
    private func cleanup(_ url: URL) {
        try? FileManager.default.removeItem(at: url)
        if recordingURL == url { recordingURL = nil }
    }

    // MARK: - 录音电平监控（声波动画用）

    private func startLevelMonitoring() {
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now(), repeating: .milliseconds(50))
        timer.setEventHandler { [weak self] in
            guard let self, let recorder = self.audioRecorder else { return }
            recorder.updateMeters()
            // averagePower 是 dB（-160...0），转换成 0...1 的线性电平。
            let power = recorder.averagePower(forChannel: 0)
            let level = self.normalizedPower(power)
            self.onAudioLevel?(level)
        }
        levelTimer = timer
        timer.resume()
    }

    private func stopLevelMonitoring() {
        levelTimer?.cancel()
        levelTimer = nil
        onAudioLevel?(0)
    }

    /// 把 dB 电平映射到 0...1，便于驱动声波 UI。
    private func normalizedPower(_ power: Float) -> Float {
        let minDb: Float = -50
        if power < minDb { return 0 }
        if power >= 0 { return 1 }
        return (power - minDb) / (0 - minDb)
    }

    // MARK: - 工具

    private func dispatchMain(_ block: @escaping () -> Void) {
        if Thread.isMainThread { block() }
        else { DispatchQueue.main.async(execute: block) }
    }

    deinit {
        levelTimer?.cancel()
        audioRecorder?.stop()
    }
}
