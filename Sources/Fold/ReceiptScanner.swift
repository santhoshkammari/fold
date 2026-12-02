import Foundation
import Vision

enum ReceiptScanner {
    static func lines(from data: Data) async -> [String] {
        await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .userInitiated).async {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                let handler = VNImageRequestHandler(data: data)
                try? handler.perform([request])
                let found = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
                cont.resume(returning: found)
            }
        }
    }

    /// Picks the amount on a "total"-style line; otherwise the largest amount. Title is the first wordy line.
    static func parse(_ lines: [String]) -> (title: String?, amount: Decimal?) {
        let pattern = try? NSRegularExpression(pattern: "\\d[\\d,]*\\.\\d{2}")
        func amounts(in line: String) -> [Decimal] {
            let range = NSRange(line.startIndex..., in: line)
            return (pattern?.matches(in: line, range: range) ?? []).compactMap {
                Range($0.range, in: line).flatMap { Decimal(string: line[$0].replacingOccurrences(of: ",", with: "")) }
            }
        }
        let totalWords = ["grand total", "total", "amount due", "net amount", "amount"]
        var chosen: Decimal?
        for key in totalWords where chosen == nil {
            for line in lines {
                let l = line.lowercased()
                if l.contains(key) && !l.contains("sub") && !l.contains("tax") {
                    if let a = amounts(in: line).max() { chosen = a; break }
                }
            }
        }
        if chosen == nil { chosen = lines.flatMap(amounts(in:)).max() }
        let title = lines.first { l in
            l.filter(\.isLetter).count >= 4 && amounts(in: l).isEmpty
        }
        return (title?.trimmingCharacters(in: .whitespaces), chosen)
    }
}
