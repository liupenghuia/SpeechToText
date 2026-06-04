//
//  SpeechRecognitionService.swift
//  SpeechToText
//
//  语音识别核心服务层。
//  职责：
//    1. 请求麦克风 / 语音识别权限。
//    2. 使用 AVAudioEngine 采集麦克风音频。
//    3. 使用 Speech framework 做实时（流式）识别。
//    4. 通过回调把状态与识别文本回传给上层（ViewModel）。
//
//  注意：macOS 上没有 AVAudioSession（那是 iOS 专有），
//  因此这里只依赖 AVAudioEngine 的输入节点即可。
//

import Foundation
import AVFoundation
import Speech

/// 识别过程中可能出现的错误，便于上层做中文提示。
enum SpeechRecognitionError: LocalizedError {
    case speechPermissionDenied        // 语音识别权限被拒绝
    case microphonePermissionDenied    // 麦克风权限被拒绝
    case recognizerUnavailable         // 当前语言环境的识别器不可用
    case audioEngineFailure(String)    // 音频引擎启动失败
    case requestCreationFailed         // 无法创建识别请求
    case dictationDisabled             // 系统「听写」未开启，识别服务不可用

    var errorDescription: String? {
        switch self {
        case .speechPermissionDenied:
            return "语音识别权限被拒绝，请在「系统设置 → 隐私与安全性 → 语音识别」中开启。"
        case .microphonePermissionDenied:
            return "麦克风权限被拒绝，请在「系统设置 → 隐私与安全性 → 麦克风」中开启。"
        case .recognizerUnavailable:
            return "当前语言的语音识别器不可用，请检查网络或系统语言设置。"
        case .audioEngineFailure(let message):
            return "音频引擎启动失败：\(message)"
        case .requestCreationFailed:
            return "无法创建语音识别请求。"
        case .dictationDisabled:
            return "语音识别不可用：请先到「系统设置 → 键盘 → 听写」中开启「听写」功能（首次需下载语言模型），再重新开始录音。"
        }
    }

    /// 判断底层 NSError 是否为「听写未开启」这一类系统错误。
    static func isDictationDisabled(_ error: Error) -> Bool {
        let nsError = error as NSError
        // 系统在听写关闭时返回 kAFAssistantErrorDomain，错误码常见为 1101；
        // 兼容性起见，同时匹配错误描述文本。
        if nsError.domain == "kAFAssistantErrorDomain" {
            return true
        }
        let message = nsError.localizedDescription.lowercased()
        return message.contains("siri and dictation are disabled")
            || message.contains("dictation")
    }
}

/// 语音识别服务。所有 UI 相关回调都派发到主线程。
/// 标记为 @MainActor 之外的内部音频回调会显式切回主线程。
final class SpeechRecognitionService {

    // MARK: - 对外回调

    /// 识别文本更新（实时回传当前完整文本）。
    var onTextUpdate: ((String) -> Void)?
    /// 识别自然结束或被停止时回调（携带是否为最终结果）。
    var onFinish: ((_ isFinal: Bool) -> Void)?
    /// 出错时回调。
    var onError: ((SpeechRecognitionError) -> Void)?

    // MARK: - 私有属性

    /// 语音识别器。默认使用简体中文；若不可用则回退到系统当前语言。
    private let recognizer: SFSpeechRecognizer?

    /// 音频引擎，用于从麦克风采集 PCM 数据。
    private let audioEngine = AVAudioEngine()

    /// 流式识别请求。
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?

    /// 当前识别任务。
    private var recognitionTask: SFSpeechRecognitionTask?

    /// 标记当前是否正在录音，避免重复启动 / 停止。
    private(set) var isRunning = false

    /// 本次录音会话中「已定稿」的文本累积。
    /// 每当一个识别段落 isFinal，就把该段文本并入这里，确保已识别内容永不被覆盖。
    private var committedText = ""

    /// 连续段落错误计数，用于在异常时避免无限重启识别段。
    private var consecutiveSegmentErrors = 0

    /// 段落代次令牌。每开启一个新识别段就自增；回调中据此忽略已被替换的旧段产生的迟到回调，
    /// 避免「续接时取消旧任务」触发的取消回调误伤新段。
    private var segmentGeneration = 0

    /// 当前句子「待定」文本：本句到目前为止识别到的最佳（最新非空）结果。
    /// 说话过程中的所有修正都只更新它，直到本句稳定后才一次性存档，避免重复。
    private var pendingText = ""

    /// 静音提交计时器。每次收到新结果就重置；停顿超过阈值即认为本句说完，提交一次。
    private var silenceTimer: DispatchWorkItem?

    /// 判定「本句说完」的静音时长（秒）。
    private let silenceCommitInterval: TimeInterval = 1.2

    // MARK: - 初始化

    init() {
        // 优先简体中文识别；若设备不支持，则用当前 locale 兜底。
        if let zh = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN")) {
            self.recognizer = zh
        } else {
            self.recognizer = SFSpeechRecognizer()
        }
    }

    // MARK: - 权限请求

    /// 依次请求语音识别与麦克风权限。
    /// - Parameter completion: 在主线程回调，`granted` 为 true 表示两个权限都已授权。
    func requestPermissions(completion: @escaping (_ granted: Bool, _ error: SpeechRecognitionError?) -> Void) {
        // 先请求语音识别权限。
        SFSpeechRecognizer.requestAuthorization { [weak self] speechStatus in
            guard let self else { return }

            guard speechStatus == .authorized else {
                self.dispatchMain { completion(false, .speechPermissionDenied) }
                return
            }

            // 再请求麦克风权限。
            self.requestMicrophonePermission { micGranted in
                if micGranted {
                    self.dispatchMain { completion(true, nil) }
                } else {
                    self.dispatchMain { completion(false, .microphonePermissionDenied) }
                }
            }
        }
    }

    /// 请求麦克风权限。macOS 13+ 使用 AVCaptureDevice 授权接口。
    private func requestMicrophonePermission(completion: @escaping (Bool) -> Void) {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            completion(true)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                completion(granted)
            }
        case .denied, .restricted:
            completion(false)
        @unknown default:
            completion(false)
        }
    }

    // MARK: - 开始识别

    /// 启动麦克风采集与实时识别。
    /// 内部会做重复启动保护。
    func start() {
        // 重复点击保护：已经在跑就直接忽略。
        guard !isRunning else { return }

        guard let recognizer, recognizer.isAvailable else {
            onError?(.recognizerUnavailable)
            return
        }

        // 清理可能残留的任务，并重置本次会话的累积状态。
        resetTask()
        committedText = ""
        consecutiveSegmentErrors = 0
        pendingText = ""
        cancelSilenceTimer()

        // 配置音频输入节点的 tap，把麦克风缓冲写入当前识别请求。
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        // 防御：采样率为 0 表示没有可用输入设备。
        guard recordingFormat.sampleRate > 0 else {
            onError?(.audioEngineFailure("未检测到可用的麦克风输入设备。"))
            resetTask()
            return
        }

        // tap 始终把音频写入「当前」识别请求；段落续接时只换 request，不动 tap。
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
        }

        // 启动音频引擎（整个会话只启动一次）。
        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            inputNode.removeTap(onBus: 0)
            onError?(.audioEngineFailure(error.localizedDescription))
            resetTask()
            return
        }

        isRunning = true

        // 启动第一个识别段。
        startRecognitionSegment()
    }

    /// 启动一个识别段落。
    /// macOS 的识别会周期性地把当前段「定稿」并结束；为了实现不丢字的长时间连续识别，
    /// 我们在段落结束后把其最终文本并入 committedText，并自动开启下一段。
    private func startRecognitionSegment() {
        guard isRunning, let recognizer else { return }

        // 本段代次令牌：回调中用它判断自己是否仍是「当前段」。
        segmentGeneration += 1
        let generation = segmentGeneration

        // 为本段创建独立的识别请求。
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true   // 开启实时部分结果回传。
        // 开启段内自动标点：让识别器按语义在句中加好标点（macOS 13+）。
        if #available(macOS 13.0, *) {
            request.addsPunctuation = true
        }
        // 如设备支持，尽量在本地识别，降低对网络的依赖。
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        self.recognitionRequest = request

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }
            // 忽略已被替换的旧段（续接 / 停止时取消旧任务会产生迟到回调）。
            guard generation == self.segmentGeneration, self.isRunning else { return }

            if let result {
                let segmentText = result.bestTranscription.formattedString

                // 关键：只在文本「非空」时更新待定句。
                // 识别器在停顿时会把 formattedString 清空以开始下一句，
                // 这种清空必须忽略——否则会把已说内容误删。
                if !segmentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    self.pendingText = segmentText
                    // 收到新内容，重置静音计时器：说话仍在继续，先不提交。
                    self.scheduleSilenceCommit()
                }

                // 对外实时显示 = 已定稿 + 当前待定句（待定句此刻可能仍在变化）。
                self.dispatchMain { self.onTextUpdate?(self.combinedText(with: self.pendingText)) }
                self.consecutiveSegmentErrors = 0

                if result.isFinal {
                    // 识别器主动定稿：立即提交本句并续接下一段。
                    self.commitPending()
                    self.restartSegmentIfNeeded()
                }
            }

            // 出错处理。
            if let error {
                // 「听写未开启」属于致命系统错误，直接停止并提示。
                if SpeechRecognitionError.isDictationDisabled(error) {
                    self.dispatchMain { self.onError?(.dictationDisabled) }
                    self.stop()
                    return
                }

                // 其它错误：先把已识别的待定句提交保留，再尝试续接下一段；
                // 连续多次失败才放弃，避免偶发错误中断整段录音。
                self.commitPending()
                self.consecutiveSegmentErrors += 1
                if self.consecutiveSegmentErrors >= 3 {
                    self.dispatchMain {
                        self.onError?(.audioEngineFailure(error.localizedDescription))
                    }
                    self.stop()
                } else {
                    self.restartSegmentIfNeeded()
                }
            }
        }
    }

    // MARK: - 句子提交（静音分段）

    /// 安排一次「静音提交」：在 silenceCommitInterval 后若无新内容，则认为本句说完并提交。
    /// 每次收到新结果都会调用它来重置计时器。
    private func scheduleSilenceCommit() {
        cancelSilenceTimer()
        let generation = segmentGeneration
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.isRunning else { return }
            // 计时器期间若已发生段切换，则放弃本次提交，交给新段处理。
            guard generation == self.segmentGeneration else { return }
            // 停顿足够久：提交本句，并重启识别段，强制识别器从干净状态开始，
            // 避免它在下一次回调里再次吐出已提交的句子（这正是「重复」的根源）。
            self.commitPending()
            self.restartSegmentIfNeeded()
        }
        silenceTimer = work
        DispatchQueue.main.asyncAfter(deadline: .now() + silenceCommitInterval, execute: work)
    }

    /// 取消静音计时器。
    private func cancelSilenceTimer() {
        silenceTimer?.cancel()
        silenceTimer = nil
    }

    /// 把当前待定句提交到已定稿文本（每句仅提交一次），并清空待定状态。
    private func commitPending() {
        cancelSilenceTimer()
        let trimmed = pendingText.trimmingCharacters(in: .whitespacesAndNewlines)
        pendingText = ""
        guard !trimmed.isEmpty else { return }
        committedText = Self.joinWithPunctuation(committedText, trimmed)
        // 提交后刷新一次显示，让界面立即反映「已定稿」状态。
        self.dispatchMain { self.onTextUpdate?(self.committedText) }
    }

    /// 停止时调用：提交最后残留的待定句并回传最终文本。
    /// 不受 isRunning 影响，确保「说完立即停止」也能保留尾句。
    private func commitLastPendingOnStop() {
        let trimmed = pendingText.trimmingCharacters(in: .whitespacesAndNewlines)
        pendingText = ""
        if !trimmed.isEmpty {
            committedText = Self.joinWithPunctuation(committedText, trimmed)
        }
        // 录音结束：把整段文本的结尾收成句号，形成自然的句子收束。
        committedText = Self.finalizeSentence(committedText)
        let finalText = committedText
        self.dispatchMain { self.onTextUpdate?(finalText) }
    }

    /// 计算对外展示文本：已定稿 + 当前段实时文本（实时显示时也用逗号衔接）。
    private func combinedText(with segmentText: String) -> String {
        if committedText.isEmpty { return segmentText }
        if segmentText.isEmpty { return committedText }
        return Self.joinWithPunctuation(committedText, segmentText)
    }

    // MARK: - 标点拼接

    /// 句末标点集合（中英文）。
    private static let sentenceEnders: Set<Character> = [
        "，", "。", "！", "？", "、", "；", "：",
        ",", ".", "!", "?", ";", ":"
    ]

    /// 把新段落智能拼接到已有文本后面：
    /// - 若前文末尾已有标点，直接相连，不重复加；
    /// - 否则在中间补一个逗号，表示「停顿后继续」，符合口语语境。
    private static func joinWithPunctuation(_ head: String, _ tail: String) -> String {
        let left = head.trimmingCharacters(in: .whitespacesAndNewlines)
        let right = tail.trimmingCharacters(in: .whitespacesAndNewlines)
        if left.isEmpty { return right }
        if right.isEmpty { return left }
        if let last = left.last, sentenceEnders.contains(last) {
            // 前文已有标点，直接衔接。
            return left + right
        }
        // 前文无标点，补逗号衔接。
        return left + "，" + right
    }

    /// 整段结束时把结尾标点收束为句号：
    /// - 末尾是逗号 / 顿号 / 分号等「停顿型」标点 → 替换为句号；
    /// - 末尾无标点 → 补句号；
    /// - 末尾已是句号 / 问号 / 叹号等「终止型」标点 → 保持不变。
    private static func finalizeSentence(_ text: String) -> String {
        var result = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let last = result.last else { return result }

        let pauseMarks: Set<Character> = ["，", "、", "；", "：", ",", ";", ":"]
        let terminators: Set<Character> = ["。", "！", "？", ".", "!", "?"]

        if terminators.contains(last) {
            return result            // 已是终止标点，不动。
        }
        if pauseMarks.contains(last) {
            result.removeLast()      // 停顿标点替换为句号。
        }
        return result + "。"
    }

    /// 在仍处于录音状态时，结束当前段任务并开启新段，实现无缝续接。
    private func restartSegmentIfNeeded() {
        guard isRunning else { return }
        // 结束当前段请求与任务，但不停止音频引擎、不移除 tap。
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil
        // 立即开启下一段，继续接收后续语音。
        startRecognitionSegment()
    }

    // MARK: - 停止识别

    /// 停止识别并释放资源。可安全重复调用。
    func stop() {
        guard isRunning else {
            // 即便未在运行也确保资源被清理干净。
            resetTask()
            return
        }
        isRunning = false
        // 使所有在途的段回调失效，防止停止后仍有迟到回调改动文本。
        segmentGeneration += 1
        cancelSilenceTimer()

        // 停止音频引擎并移除 tap。
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.inputNode.removeTap(onBus: 0)

        // 告知识别请求音频结束，让其输出最终结果。
        recognitionRequest?.endAudio()

        // 取消任务并清空引用。
        resetTask()

        // 提交尚未静音提交的最后一句，避免「说完立即停止」时丢失尾句。
        commitLastPendingOnStop()

        dispatchMain { self.onFinish?(false) }
    }

    // MARK: - 资源清理

    /// 取消并释放识别任务与请求。
    private func resetTask() {
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil
    }

    // MARK: - 工具

    /// 统一切到主线程执行 UI 回调。
    private func dispatchMain(_ block: @escaping () -> Void) {
        if Thread.isMainThread {
            block()
        } else {
            DispatchQueue.main.async(execute: block)
        }
    }

    deinit {
        // 兜底释放，避免对象销毁时音频引擎仍在运行。
        silenceTimer?.cancel()
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionTask?.cancel()
    }
}
