import Foundation

struct PriceParser {

    func parse(_ text: String) -> Double? {

        var value = text
            .uppercased()
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        // Remove whitespace.
        value = value.replacingOccurrences(
            of: #"\s+"#,
            with: "",
            options: .regularExpression
        )
        
        // MARK: - OCR Decimal Separator Correction

        if value.range(
            of: #"^\$?\d+:\d{2}$"#,
            options: .regularExpression
        ) != nil {

            value = value.replacingOccurrences(
                of: ":",
                with: "."
            )

        }

        // MARK: - Prices in cents

        let centsPattern = #"^(\d+)(?:¢|C|CENT|CENTS)$"#

        if value.range(
            of: centsPattern,
            options: .regularExpression
        ) != nil {

            let digits = value.replacingOccurrences(
                of: #"[^0-9]"#,
                with: "",
                options: .regularExpression
            )

            guard let cents = Double(digits),
                  cents.isFinite,
                  cents >= 0 else {
                return nil
            }

            return cents / 100.0
        }

        // MARK: - Prices in dollars

        if value.hasPrefix("$") {
            value.removeFirst()
        }

        let dollarPattern = #"^(?:\d+\.\d{1,2}|\.\d{1,2})$"#

        guard value.range(
            of: dollarPattern,
            options: .regularExpression
        ) != nil,
        let price = Double(value),
        price.isFinite,
        price >= 0 else {
            return nil
        }

        return price
    }
}
