import Foundation
import Vision
import UIKit

struct BusinessCardFields {
    var name = ""
    var company = ""
    var role = ""
    var phone = ""
    var email = ""
    var location = ""
    var rawText = ""
}

enum BusinessCardOCR {
    static func recognize(imageData: Data) async -> BusinessCardFields {
        guard let image = UIImage(data: imageData), let cgImage = image.cgImage else { return BusinessCardFields() }
        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                let lines = (request.results as? [VNRecognizedTextObservation] ?? []).compactMap { $0.topCandidates(1).first?.string }
                continuation.resume(returning: parse(lines))
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["ja-JP", "en-US"]
            request.usesLanguageCorrection = true
            DispatchQueue.global(qos: .userInitiated).async {
                do { try VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request]) }
                catch { continuation.resume(returning: BusinessCardFields()) }
            }
        }
    }

    static func parse(_ lines: [String]) -> BusinessCardFields {
        var result = BusinessCardFields()
        let clean = lines.map(normalize).filter { !$0.isEmpty }
        result.rawText = clean.joined(separator: "\n")
        guard !clean.isEmpty else { return result }

        if let line = clean.first(where: { email(in: $0) != nil }) { result.email = email(in: line) ?? "" }
        if let line = clean.first(where: { phone(in: $0) != nil }) { result.phone = phone(in: line) ?? "" }
        result.location = clean.first(where: isAddress) ?? ""

        let companyWords = ["株式会社", "有限会社", "合同会社", "Inc", "Corp", "Co.", "Ltd", "会社"]
        result.company = clean.first { line in companyWords.contains { line.localizedCaseInsensitiveContains($0) } } ?? ""
        let roleWords = ["代表取締役", "取締役", "代表", "社長", "部長", "課長", "店長", "営業", "Designer", "Director", "Manager", "CEO"]
        result.role = clean.first { line in line != result.company && roleWords.contains { line.localizedCaseInsensitiveContains($0) } } ?? ""

        if let labelled = clean.compactMap(nameAfterLabel).first { result.name = labelled }
        if result.name.isEmpty {
            let excluded = Set([result.email, result.phone, result.location, result.company, result.role].filter { !$0.isEmpty })
            result.name = clean.first { isNameCandidate($0, excluded: excluded) } ?? ""
        }
        return result
    }

    private static func normalize(_ value: String) -> String {
        var value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        value = value.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? value
        value = value.replacingOccurrences(of: "＠", with: "@").replacingOccurrences(of: "．", with: ".")
            .replacingOccurrences(of: "‐", with: "-").replacingOccurrences(of: "－", with: "-").replacingOccurrences(of: "ー", with: "-")
        if value.contains("@") { value = value.replacingOccurrences(of: " ", with: "") }
        return value
    }

    private static func firstMatch(_ pattern: String, in value: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let range = NSRange(value.startIndex..<value.endIndex, in: value)
        guard let match = regex.firstMatch(in: value, range: range), let matchRange = Range(match.range, in: value) else { return nil }
        return String(value[matchRange])
    }

    private static func email(in line: String) -> String? {
        firstMatch(#"[A-Z0-9._%+\-]+@[A-Z0-9.\-]+\.[A-Z]{2,}"#, in: line)
    }

    private static func phone(in line: String) -> String? {
        guard let candidate = firstMatch(#"(?:\+81|0)[0-9()\- ]{8,16}"#, in: line) else { return nil }
        let digits = candidate.filter(\.isNumber)
        guard (10...15).contains(digits.count) else { return nil }
        return candidate.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isAddress(_ line: String) -> Bool {
        line.contains("〒") || firstMatch(#"[0-9]{3}\-?[0-9]{4}"#, in: line) != nil || line.contains("都") || (line.contains("区") && line.count > 5)
    }

    private static func nameAfterLabel(_ line: String) -> String? {
        let candidate = line.replacingOccurrences(of: #"^(名前|氏名|姓名|Name)\s*[:：]?\s*"#, with: "", options: [.regularExpression, .caseInsensitive])
        guard candidate != line else { return nil }
        return isNameShape(candidate) ? candidate : nil
    }

    private static func isNameCandidate(_ line: String, excluded: Set<String>) -> Bool {
        guard !excluded.contains(line), !line.contains("〒"), !line.localizedCaseInsensitiveContains("http"), !line.localizedCaseInsensitiveContains("www") else { return false }
        guard !line.contains(where: { $0.isNumber }), line.count >= 2, line.count <= 20 else { return false }
        let rejectWords = ["株式会社", "有限会社", "合同会社", "代表取締役", "営業部", "電話", "携帯", "メール", "住所", "http", "@"]
        guard !rejectWords.contains(where: { line.localizedCaseInsensitiveContains($0) }) else { return false }
        return isNameShape(line)
    }

    private static func isNameShape(_ line: String) -> Bool {
        let compact = line.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "　", with: "")
        let japaneseName = compact.range(of: #"^[\p{Han}\p{Hiragana}\p{Katakana}]{2,6}$"#, options: .regularExpression) != nil
        let westernName = line.range(of: #"^[A-Za-z]+(?:[ .'-][A-Za-z]+){1,3}$"#, options: .regularExpression) != nil
        return japaneseName || westernName
    }
}
