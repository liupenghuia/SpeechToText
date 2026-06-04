import AppKit
import Combine
import Foundation

@MainActor
final class AppCoordinator: NSObject {
    static let shared = AppCoordinator()

    private var menuBarController: MenuBarController?
    private var transcriber: SpeechTranscriber?

    func configure(with transcriber: SpeechTranscriber) {
        self.transcriber = transcriber

        if menuBarController == nil {
            menuBarController = MenuBarController()
        }

        menuBarController?.bind(to: transcriber)
    }

    func showMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.windows.first?.makeKeyAndOrderFront(nil)
    }
}
