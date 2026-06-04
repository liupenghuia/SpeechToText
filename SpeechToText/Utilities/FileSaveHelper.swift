//
//  FileSaveHelper.swift
//  SpeechToText
//
//  使用 macOS 原生 NSSavePanel 把文本保存为 .txt 文件。
//  在沙盒环境下，NSSavePanel 返回的 URL 已自动获得用户授予的写权限。
//

import Foundation
import AppKit
import UniformTypeIdentifiers

enum FileSaveHelper {

    /// 保存过程中的错误类型。
    enum SaveError: LocalizedError {
        case cancelled              // 用户取消了保存面板
        case writeFailed(String)    // 写入磁盘失败

        var errorDescription: String? {
            switch self {
            case .cancelled:
                return "已取消保存。"
            case .writeFailed(let message):
                return message
            }
        }
    }

    /// 弹出保存面板并写入文本。
    /// - Parameters:
    ///   - text: 要保存的文本内容。
    ///   - completion: 在主线程回调，成功返回写入的文件 URL。
    @MainActor
    static func saveTextToFile(_ text: String,
                              completion: @escaping (Result<URL, Error>) -> Void) {
        let panel = NSSavePanel()
        panel.title = "保存文本"
        panel.message = "请选择保存位置与文件名"
        panel.nameFieldStringValue = defaultFileName()
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false

        // 限定为纯文本类型。
        if let txtType = UTType(filenameExtension: "txt") {
            panel.allowedContentTypes = [txtType]
        } else {
            panel.allowedContentTypes = [.plainText]
        }

        panel.begin { response in
            guard response == .OK, let url = panel.url else {
                completion(.failure(SaveError.cancelled))
                return
            }

            do {
                // 以 UTF-8 写入，保证中文正常保存。
                try text.write(to: url, atomically: true, encoding: .utf8)
                completion(.success(url))
            } catch {
                completion(.failure(SaveError.writeFailed(error.localizedDescription)))
            }
        }
    }

    /// 生成带时间戳的默认文件名，例如：语音转文字_2026-06-04_23-10.txt
    private static func defaultFileName() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm"
        let timestamp = formatter.string(from: Date())
        return "语音转文字_\(timestamp).txt"
    }
}
