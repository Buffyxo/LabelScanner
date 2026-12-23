import Foundation

struct TextNormalizer {

    // MARK: - Cyrillic Lookalikes

    private let cyrillicToLatin: [Character: Character] = [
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
        "У": "Y",
        "І": "I",
        "Ј": "J",
        "Ѕ": "S",
        "и": "U"
    ]

    // MARK: - Normalization

    func normalize(_ text: String) -> String {

        let uppercase = text.uppercased()

        let corrected = String(
            uppercase.map { character in
                cyrillicToLatin[character] ?? character
            }
        )

        return corrected
            .replacingOccurrences(
                of: "\\s+",
                with: " ",
                options: .regularExpression
            )
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
    }

    // MARK: - Cyrillic Detection

    func containsCyrillic(_ text: String) -> Bool {

        text.range(
            of: #"\p{Script=Cyrillic}"#,
            options: .regularExpression
        ) != nil
    }
}
