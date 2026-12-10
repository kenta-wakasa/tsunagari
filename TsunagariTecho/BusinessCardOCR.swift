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

    private static func parse(_ lines: [String]) -> BusinessCardFields {
        var result = BusinessCardFields()
        result.rawText = lines.joined(separator: "\n")
        let clean = lines.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        result.email = clean.first(where: { $0.range(of: #"[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}"#, options: [.regularExpression, .caseInsensitive]) != nil }) ?? ""
        result.phone = clean.first(where: { $0.range(of: #"(?:\+81|0)[\d\-() ]{8,}"#, options: .regularExpression) != nil }) ?? ""
        result.location = clean.first(where: { $0.contains("〒") || $0.range(of: #"\d{3}-\d{4}"#, options: .regularExpression) != nil }) ?? ""

        let companyWords = ["株式会社", "有限会社", "合同会社", "Inc", "Corp", "Co.", "Ltd", "代表", "会社"]
        result.company = clean.first(where: { line in companyWords.contains(where: { line.localizedCaseInsensitiveContains($0) }) }) ?? ""
        let roleWords = ["代表取締役", "取締役", "代表", "社長", "部長", "課長", "店長", "編集", "営業", "Designer", "Director", "Manager"]
        result.role = clean.first(where: { line in roleWords.contains(where: { line.localizedCaseInsensitiveContains($0) }) && line != result.company }) ?? ""

        let excluded = [result.email, result.phone, result.location, result.company, result.role].filter { !$0.isEmpty }
        result.name = clean.first(where: { line in
            !excluded.contains(line) && line.count >= 2 && line.count <= 12 &&
            !line.contains("〒") && !line.contains("http") && !line.contains("www") &&
            line.range(of: #"[0-9]"#, options: .regularExpression) == nil
        }) ?? ""
        return result
    }
}
