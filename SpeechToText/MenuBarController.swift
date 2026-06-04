import AppKit
import Combine
import Foundation

@MainActor
final class MenuBarController: NSObject {
    private let statusItem: NSStatusItem
    private let menu = NSMenu()
    private let toggleRecordingItem = NSMenuItem(title: "开始录音", action: nil, keyEquivalent: "")
    private let copyItem = NSMenuItem(title: "复制转写", action: nil, keyEquivalent: "")
    private let clearItem = NSMenuItem(title: "清空转写", action: nil, keyEquivalent: "")
    private let openSavedLocationItem = NSMenuItem(title: "打开保存位置", action: nil, keyEquivalent: "")
    private let showWindowItem = NSMenuItem(title: "显示窗口", action: nil, keyEquivalent: "")
    private let quitItem = NSMenuItem(title: "退出", action: nil, keyEquivalent: "")

    private var recordingCancellable: AnyCancellable?
    private weak var boundTranscriber: SpeechTranscriber?

    override init() {
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        configureMenu()
        configureStatusItem()
    }

    func bind(to transcriber: SpeechTranscriber) {
        boundTranscriber = transcriber
        recordingCancellable?.cancel()

        recordingCancellable = Publishers.Merge4(
            transcriber.$phase.map { _ in () },
            transcriber.$transcript.map { _ in () },
            transcriber.$savedFileMessage.map { _ in () },
            transcriber.$lastSavedTranscriptURL.map { _ in () }
        )
        .receive(on: RunLoop.main)
        .sink { [weak self] in
            self?.refreshUI()
        }

        refreshUI()
    }

    private func configureStatusItem() {
        statusItem.button?.image = NSImage(
            systemSymbolName: "mic.fill",
            accessibilityDescription: "SpeechToText"
        )
        statusItem.button?.image?.isTemplate = true
        statusItem.menu = menu
    }

    private func configureMenu() {
        let items = [
            showWindowItem,
            .separator(),
            toggleRecordingItem,
            copyItem,
            clearItem,
            openSavedLocationItem,
            .separator(),
            quitItem
        ]

        items.forEach { menu.addItem($0) }

        showWindowItem.target = self
        showWindowItem.action = #selector(showWindow)

        toggleRecordingItem.target = self
        toggleRecordingItem.action = #selector(toggleRecording)

        copyItem.target = self
        copyItem.action = #selector(copyTranscript)

        clearItem.target = self
        clearItem.action = #selector(clearTranscript)

        openSavedLocationItem.target = self
        openSavedLocationItem.action = #selector(openSavedLocation)

        quitItem.target = self
        quitItem.action = #selector(quitApp)
    }

    private func refreshUI() {
        guard let transcriber = boundTranscriber else { return }

        toggleRecordingItem.title = transcriber.isRecording ? "停止录音" : "开始录音"
        copyItem.isEnabled = !transcriber.transcript.isEmpty
        clearItem.isEnabled = !transcriber.transcript.isEmpty
        openSavedLocationItem.isEnabled = transcriber.lastSavedTranscriptURL != nil
        statusItem.button?.image = NSImage(
            systemSymbolName: transcriber.isRecording ? "mic.circle.fill" : "mic.fill",
            accessibilityDescription: "SpeechToText"
        )
        statusItem.button?.image?.isTemplate = true
        statusItem.button?.toolTip = transcriber.statusMessage
    }

    @objc private func showWindow() {
        AppCoordinator.shared.showMainWindow()
    }

    @objc private func toggleRecording() {
        guard let transcriber = boundTranscriber else { return }
        Task { @MainActor in
            await transcriber.toggleRecording()
        }
    }

    @objc private func copyTranscript() {
        boundTranscriber?.copyTranscriptToPasteboard()
    }

    @objc private func clearTranscript() {
        boundTranscriber?.clearTranscript()
    }

    @objc private func openSavedLocation() {
        boundTranscriber?.openLastSavedLocation()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
