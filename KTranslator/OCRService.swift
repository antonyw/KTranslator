//
//  OCRService.swift
//  KTranslator
//

import AppKit
import CoreText
import Vision

// MARK: - Smart Text Processor
struct SmartTextProcessor {
    
    struct RecognizedLine {
        let text: String
        let rect: CGRect // Normalized coordinates in Vision system (0..1, origin at bottom-left)
    }
    
    /// Processes Vision observations using visual geometry and linguistic heuristics
    static func processObservations(_ observations: [VNRecognizedTextObservation], mode: OCRLineBreakMode = .smart) -> String {
        guard !observations.isEmpty else { return "" }
        
        if mode == .preserve {
            let recognizedStrings = observations.compactMap { $0.topCandidates(1).first?.string }
            return recognizedStrings.joined(separator: "\n")
        }
        
        // 1. Extract text and bounding boxes
        var rawLines: [RecognizedLine] = observations.compactMap { obs in
            guard let top = obs.topCandidates(1).first?.string else { return nil }
            let trimmed = top.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { return nil }
            return RecognizedLine(text: trimmed, rect: obs.boundingBox)
        }
        
        guard !rawLines.isEmpty else { return "" }
        if rawLines.count == 1 { return rawLines[0].text }
        
        // 2. Sort observations into natural top-to-bottom, left-to-right reading order
        rawLines.sort { a, b in
            let verticalOverlap = abs(a.rect.midY - b.rect.midY)
            let avgHeight = (a.rect.height + b.rect.height) / 2
            if verticalOverlap < avgHeight * 0.4 {
                return a.rect.minX < b.rect.minX
            }
            return a.rect.maxY > b.rect.maxY // Vision origin is bottom-left; larger Y is higher up
        }
        
        if mode == .mergeAll {
            var fullMerged = ""
            for (idx, line) in rawLines.enumerated() {
                if idx == 0 {
                    fullMerged = line.text
                } else {
                    fullMerged = smartMerge(previousText: fullMerged, nextText: line.text)
                }
            }
            return fullMerged
        }
        
        // 3. Smart mode: Geometry + Linguistic heuristics
        let maxWidth = rawLines.map { $0.rect.width }.max() ?? 1.0
        let maxRight = rawLines.map { $0.rect.maxX }.max() ?? 1.0
        let minLeft = rawLines.map { $0.rect.minX }.min() ?? 0.0
        let avgHeight = rawLines.map { $0.rect.height }.reduce(0, +) / CGFloat(rawLines.count)
        
        var result = ""
        var currentParagraphBuffer = ""
        
        for i in 0..<rawLines.count {
            let current = rawLines[i]
            
            if i == 0 {
                currentParagraphBuffer = current.text
                continue
            }
            
            let previous = rawLines[i - 1]
            let isHardBreak = shouldKeepHardBreak(
                prev: previous,
                curr: current,
                maxWidth: maxWidth,
                maxRight: maxRight,
                minLeft: minLeft,
                avgHeight: avgHeight
            )
            
            if isHardBreak {
                if !result.isEmpty {
                    result += "\n"
                }
                result += currentParagraphBuffer
                currentParagraphBuffer = current.text
            } else {
                currentParagraphBuffer = smartMerge(previousText: currentParagraphBuffer, nextText: current.text)
            }
        }
        
        if !currentParagraphBuffer.isEmpty {
            if !result.isEmpty {
                result += "\n"
            }
            result += currentParagraphBuffer
        }
        
        return result
    }
    
    /// Cleans and formats raw string without Vision bounding boxes
    static func cleanRawText(_ rawText: String, mode: OCRLineBreakMode = .smart) -> String {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        
        if mode == .preserve {
            return rawText
        }
        
        // Split by lines
        let rawLines = trimmed.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        
        if mode == .mergeAll {
            var fullMerged = ""
            for line in rawLines where !line.isEmpty {
                if fullMerged.isEmpty {
                    fullMerged = line
                } else {
                    fullMerged = smartMerge(previousText: fullMerged, nextText: line)
                }
            }
            return fullMerged
        }
        
        // Smart mode for raw text
        var paragraphs: [String] = []
        var currentLines: [String] = []
        
        for line in rawLines {
            if line.isEmpty {
                if !currentLines.isEmpty {
                    paragraphs.append(mergeTextLines(currentLines))
                    currentLines.removeAll()
                }
            } else {
                currentLines.append(line)
            }
        }
        
        if !currentLines.isEmpty {
            paragraphs.append(mergeTextLines(currentLines))
        }
        
        return paragraphs.joined(separator: "\n")
    }
    
    private static func mergeTextLines(_ lines: [String]) -> String {
        guard !lines.isEmpty else { return "" }
        var result = lines[0]
        
        for i in 1..<lines.count {
            let prev = lines[i - 1]
            let curr = lines[i]
            
            // Check if current is bullet or list item
            if isListOrBullet(curr) {
                result += "\n" + curr
                continue
            }
            
            // If previous line ends with strong punctuation and looks like a distinct sentence/heading
            if hasTerminalPunctuation(prev) && (prev.count < 30 || curr.count < 30) {
                result += "\n" + curr
                continue
            }
            
            result = smartMerge(previousText: result, nextText: curr)
        }
        
        return result
    }
    
    // MARK: - Geometry & Break Evaluation
    private static func shouldKeepHardBreak(
        prev: RecognizedLine,
        curr: RecognizedLine,
        maxWidth: CGFloat,
        maxRight: CGFloat,
        minLeft: CGFloat,
        avgHeight: CGFloat
    ) -> Bool {
        let prevText = prev.text.trimmingCharacters(in: .whitespaces)
        let currText = curr.text.trimmingCharacters(in: .whitespaces)
        
        // 1. List item / Bullet point detection on current line
        if isListOrBullet(currText) {
            return true
        }
        
        // 2. Code or comment markers
        if isCodeOrSpecialSyntax(prevText: prevText, currText: currText) {
            return true
        }
        
        // 3. Significant vertical gap between lines (paragraph spacing)
        // In Vision coordinates, higher Y is higher on page.
        // Vertical gap between bottom of prev and top of curr:
        let verticalGap = prev.rect.minY - curr.rect.maxY
        if verticalGap > avgHeight * 0.75 {
            return true
        }
        
        // 4. Significant font height difference (e.g. Header / Title)
        if prev.rect.height > avgHeight * 1.35 || curr.rect.height > avgHeight * 1.35 {
            return true
        }
        
        // 5. Paragraph indentation on current line
        let currIndent = curr.rect.minX - minLeft
        let prevIndent = prev.rect.minX - minLeft
        if currIndent > avgHeight * 0.8 && prevIndent < avgHeight * 0.4 {
            return true
        }
        
        // 6. Sentence terminal punctuation + Line didn't reach the right edge (explicit user newline)
        if hasTerminalPunctuation(prevText) {
            let reachedRightEdge = (prev.rect.maxX >= maxRight - (avgHeight * 0.8)) || (prev.rect.width >= maxWidth * 0.85)
            if !reachedRightEdge {
                return true
            }
        }
        
        // 7. Colon at the end of previous line usually introduces list or quotation
        if prevText.hasSuffix(":") || prevText.hasSuffix("：") {
            return true
        }
        
        return false
    }
    
    // MARK: - Smart Linguistic Merge
    static func smartMerge(previousText: String, nextText: String) -> String {
        let prev = previousText
        let next = nextText.trimmingCharacters(in: .whitespaces)
        
        guard let lastChar = prev.last, let firstChar = next.first else {
            return prev + next
        }
        
        // 1. Hyphen de-hyphenation (e.g. "multi-" + "platform" -> "multiplatform")
        if lastChar == "-" || lastChar == "‐" {
            let withoutHyphen = String(prev.dropLast())
            if let charBeforeHyphen = withoutHyphen.last, charBeforeHyphen.isLetter && firstChar.isLetter {
                // If it's a common hyphenated compound word like "state-of-the-" + "art", keep hyphen
                // Otherwise for broken single words, remove hyphen
                return withoutHyphen + next
            }
        }
        
        // 2. CJK to CJK: Direct concatenate without space
        if isCJK(lastChar) && isCJK(firstChar) {
            return prev + next
        }
        
        // 3. CJK punctuation to CJK / Latin
        if isCJKPunctuation(lastChar) {
            return prev + next
        }
        if isCJKPunctuation(firstChar) {
            return prev + next
        }
        
        // 4. CJK to Latin or Latin to CJK: insert single space
        if (isCJK(lastChar) && (firstChar.isLetter || firstChar.isNumber)) ||
           ((lastChar.isLetter || lastChar.isNumber) && isCJK(firstChar)) {
            return prev + " " + next
        }
        
        // 5. Latin/Number/Punctuation to Latin/Number: insert single space
        if lastChar == " " {
            return prev + next
        }
        
        return prev + " " + next
    }
    
    // MARK: - Helper Checkers
    private static func isListOrBullet(_ text: String) -> Bool {
        let pattern = #"^([0-9]{1,3}[\.\)、]|[•\-\*\⁃\–\—\·\⁃]|[\(（][0-9a-zA-Z一二三四五六七八九十]+[\)）]|[①②③④⑤⑥⑦⑧⑨⑩]|[一二三四五六七八九十]+[、\.\s]|Step\s*\d+|第[0-9一二三四五六七八九十]+[章节条部分款])"#
        return text.range(of: pattern, options: .regularExpression) != nil
    }
    
    private static func hasTerminalPunctuation(_ text: String) -> Bool {
        let terminalChars = CharacterSet(charactersIn: "。！？!?")
        if let last = text.unicodeScalars.last, terminalChars.contains(last) {
            return true
        }
        // Handle cases ending with quote following punctuation, e.g. 。” or !"
        if text.hasSuffix("。”") || text.hasSuffix("！”") || text.hasSuffix("？”") ||
           text.hasSuffix(".\"") || text.hasSuffix("!\"") || text.hasSuffix("?\"") {
            return true
        }
        return false
    }
    
    private static func isCodeOrSpecialSyntax(prevText: String, currText: String) -> Bool {
        if prevText.hasSuffix("{") || prevText.hasSuffix("}") || prevText.hasSuffix(";") {
            return true
        }
        if currText.hasPrefix("//") || currText.hasPrefix("/*") || currText.hasPrefix("#") || currText.hasPrefix("```") {
            return true
        }
        return false
    }
    
    private static func isCJK(_ char: Character) -> Bool {
        for scalar in char.unicodeScalars {
            // CJK Unified Ideographs & Extensions
            if (0x4E00...0x9FFF).contains(scalar.value) ||
               (0x3400...0x4DBF).contains(scalar.value) ||
               (0x20000...0x2A6DF).contains(scalar.value) ||
               // Hiragana & Katakana
               (0x3040...0x309F).contains(scalar.value) ||
               (0x30A0...0x30FF).contains(scalar.value) ||
               // Hangul Syllables & Jamo
               (0xAC00...0xD7AF).contains(scalar.value) ||
               (0x1100...0x11FF).contains(scalar.value) {
                return true
            }
        }
        return false
    }
    
    private static func isCJKPunctuation(_ char: Character) -> Bool {
        let punctScalars: Set<UInt32> = [
            0x3001, // 、
            0x3002, // 。
            0xFF0C, // ，
            0xFF01, // ！
            0xFF1F, // ？
            0xFF1A, // ：
            0xFF1B, // ；
            0x201C, 0x201D, // “ ”
            0x2018, 0x2019, // ‘ ’
            0x300A, 0x300B, // 《 》
            0x3008, 0x3009, // 〈 〉
            0x3010, 0x3011, // 【 】
            0xFF08, 0xFF09  // （ ）
        ]
        for scalar in char.unicodeScalars {
            if punctScalars.contains(scalar.value) {
                return true
            }
        }
        return false
    }
}

// MARK: - OCR Service
class OCRService {
    static let shared = OCRService()
    
    private static let supportedLanguages = ["en-US", "zh-Hans", "zh-Hant", "ja-JP", "ko-KR", "fr-FR", "de-DE", "es-ES"]
    private var isWarmingUp = false
    
    private init() {}
    
    /// Pre-warms Vision's CRImageReader and Apple Neural Engine / Espresso OCR models in the background on app launch
    /// so that the first user-initiated screenshot OCR does not block for ~10-12 seconds on cold model initialization.
    func warmup() {
        guard !isWarmingUp else { return }
        isWarmingUp = true
        
        DispatchQueue.global(qos: .utility).async {
            guard let dummyImage = Self.makeWarmupImage() else { return }
            let requestHandler = VNImageRequestHandler(cgImage: dummyImage, options: [:])
            let request = VNRecognizeTextRequest { _, _ in }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = Self.supportedLanguages
            try? requestHandler.perform([request])
        }
    }
    
    private static func makeWarmupImage() -> CGImage? {
        let width = 120
        let height = 40
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }
        
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        
        let font = CTFontCreateWithName("PingFangSC-Regular" as CFString, 18, nil)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: CGColor(red: 0, green: 0, blue: 0, alpha: 1)
        ]
        let attrString = NSAttributedString(string: "Hello 你好", attributes: attributes)
        let line = CTLineCreateWithAttributedString(attrString)
        context.textPosition = CGPoint(x: 8, y: 12)
        CTLineDraw(line, context)
        
        return context.makeImage()
    }
    
    /// Recognizes text from a CGImage using Apple's Vision framework (offline, hardware accelerated)
    func recognizeText(from image: CGImage, mode: OCRLineBreakMode? = nil, completion: @escaping (Result<String, Error>) -> Void) {
        let requestHandler = VNImageRequestHandler(cgImage: image, options: [:])
        
        let request = VNRecognizeTextRequest { request, error in
            if let error = error {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
                return
            }
            
            guard let observations = request.results as? [VNRecognizedTextObservation] else {
                DispatchQueue.main.async {
                    completion(.success(""))
                }
                return
            }
            
            // Determine line break handling mode
            let effectiveMode: OCRLineBreakMode
            if let explicitMode = mode {
                effectiveMode = explicitMode
            } else {
                let savedRaw = UserDefaults.standard.string(forKey: "ocrLineBreakMode") ?? OCRLineBreakMode.smart.rawValue
                effectiveMode = OCRLineBreakMode(rawValue: savedRaw) ?? .smart
            }
            
            let processedText = SmartTextProcessor.processObservations(observations, mode: effectiveMode)
            
            DispatchQueue.main.async {
                completion(.success(processedText))
            }
        }
        
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = Self.supportedLanguages
        
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try requestHandler.perform([request])
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }
    }
}
