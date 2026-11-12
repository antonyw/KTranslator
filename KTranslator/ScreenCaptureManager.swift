//
//  ScreenCaptureManager.swift
//  KTranslator
//

import AppKit
import Vision
import ImageIO

class ScreenCaptureManager {
    static let shared = ScreenCaptureManager()
    
    private let tempFilePath: String = {
        let tempDir = NSTemporaryDirectory()
        return (tempDir as NSString).appendingPathComponent("ktranslator_ocr_\(ProcessInfo.processInfo.processIdentifier).png")
    }()
    
    private init() {}
    
    /// Starts native interactive screen capture saving to temp file, then performs offline OCR
    func startCropAndOCR(
        onCaptureSuccess: (() -> Void)? = nil,
        onCancel: (() -> Void)? = nil,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        // Clean up any leftover temp file
        try? FileManager.default.removeItem(atPath: tempFilePath)
        
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            process.arguments = ["-i", "-x", self.tempFilePath]
            
            do {
                try process.run()
                process.waitUntilExit()
                
                DispatchQueue.main.async {
                    // Check if screenshot file was created (user didn't press ESC)
                    guard FileManager.default.fileExists(atPath: self.tempFilePath) else {
                        onCancel?()
                        return
                    }
                    
                    // Immediately notify caller so the translation window is pulled up right after capture,
                    // without waiting for Vision OCR model initialization or inference to finish.
                    onCaptureSuccess?()
                    
                    let fileURL = URL(fileURLWithPath: self.tempFilePath)
                    guard let imageSource = CGImageSourceCreateWithURL(fileURL as CFURL, nil),
                          let cgImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil) else {
                        try? FileManager.default.removeItem(atPath: self.tempFilePath)
                        completion(.failure(NSError(domain: "ScreenCaptureManager", code: 500, userInfo: [NSLocalizedDescriptionKey: L10n.screenshotReadError])))
                        return
                    }
                    
                    OCRService.shared.recognizeText(from: cgImage) { result in
                        try? FileManager.default.removeItem(atPath: self.tempFilePath)
                        completion(result)
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }
    }
}
