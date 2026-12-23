import Foundation

struct OCRCorrectionService {

    // MARK: - Numeric Correction

    func correctNumericText(_ text: String) -> String {

        text.uppercased()
            .replacingOccurrences(of: "O", with: "0")
            .replacingOccurrences(of: "I", with: "1")
            .replacingOccurrences(of: "L", with: "1")
            .replacingOccurrences(of: "S", with: "5")
            .replacingOccurrences(of: "Z", with: "2")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
