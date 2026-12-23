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
    
    // MARK: - Item Number Correction

    func correctItemNumber(_ text: String) -> String {

        let replacements: [Character: Character] = [
            "А": "A",
            "В": "B",
            "С": "C",
            "Е": "E",
            "Н": "H",
            "К": "K",
            "М": "M",
            "О": "O",
            "Р": "P",
            "Т": "T",
            "Х": "X",
            "І": "I",
            "И": "U"
        ]

        let corrected = text.uppercased().map {
            replacements[$0] ?? $0
        }

        return String(corrected)
            .replacingOccurrences(
                of: "\\s+",
                with: "",
                options: .regularExpression
            )
    }

}

