import Foundation
import CoreGraphics

struct SpatialFieldExtractor {

    private let normalizer = TextNormalizer()
    private let correctionService = OCRCorrectionService()
    private let priceParser = PriceParser()
    
    // MARK: - Public Extraction Methods
    
    func extractItemNumber(
        from blocks: [RecognizedTextBlock]
    ) -> String? {

        guard let value = extractTextBelow(
            anchor: "ITEM NUMBER",
            until: "DESCRIPTION",
            from: blocks
        )
        ?? extractText(
            anchor: "ITEM NUMBER",
            from: blocks
        ) else {
            return nil
        }

        return correctionService.correctItemNumber(value)
    }
    
    func extractPrice(
        from blocks: [RecognizedTextBlock]
    ) -> Double? {

        guard let value = extractText(
            anchor: "PRICE",
            from: blocks
        ) else {
            return nil
        }

        return priceParser.parse(value)
    }
    
    func extractDescription(
        from blocks: [RecognizedTextBlock]
    ) -> String? {

        guard let value =
            extractTextBelow(
                anchor: "DESCRIPTION",
                until: "MIN QTY",
                from: blocks
            )
            ?? extractText(
                anchor: "DESCRIPTION",
                from: blocks
            )
        else {
            return nil
        }

        let cleaned = cleanDescription(value)

        return cleaned.isEmpty ? nil : cleaned
    }

    func extractMinQty(
        from blocks: [RecognizedTextBlock]
    ) -> Int? {

        extractQuantity(
            anchor: "MIN QTY",
            from: blocks
        )
    }

    func extractCtnQty(
        from blocks: [RecognizedTextBlock]
    ) -> Int? {

        extractQuantity(
            anchor: "CTN QTY",
            from: blocks
        )
    }
    
    // MARK: - Generic Text Extraction

    private func extractText(
        anchor: String,
        from blocks: [RecognizedTextBlock]
    ) -> String? {

        // Case 1: Anchor and value in the same block

        for block in blocks {

            let text = normalizer.normalize(block.text)

            if text.hasPrefix(anchor + " ")
                || text.hasPrefix(anchor + ":") {

                let value = String(
                    text.dropFirst(anchor.count)
                )
                .trimmingCharacters(
                    in: CharacterSet(charactersIn: ": ")
                )

                if !value.isEmpty {
                    return value
                }
            }
        }

        // Case 2: Anchor and value in separate blocks

        guard let anchorBlock = blocks.first(where: {
            containsAnchor(anchor, in: $0.text)
        }) else {
            return nil
        }

        let candidates = blocks.filter { block in

            let isToRight =
                block.centerX > anchorBlock.bounds.maxX

            let verticalDistance =
                abs(block.centerY - anchorBlock.centerY)

            let tolerance =
                max(anchorBlock.height, block.height) * 0.6

            return block.id != anchorBlock.id
                && isToRight
                && verticalDistance <= tolerance
        }

        guard let nearest = candidates.min(by: {
            distance(from: anchorBlock, to: $0)
                < distance(from: anchorBlock, to: $1)
        }) else {
            return nil
        }

        let value = normalizer.normalize(nearest.text)

        guard !value.isEmpty else {
            return nil
        }

        return value
    }
    
    // MARK: - Vertical Text Extraction

    private func extractTextBelow(
        anchor: String,
        until nextAnchor: String,
        from blocks: [RecognizedTextBlock]
    ) -> String? {

        // Locate the starting heading
        guard let anchorBlock = blocks.first(where: {
            normalizer.normalize($0.text) == anchor
        }) else {
            return nil
        }

        // Locate the ending heading
        guard let nextAnchorBlock = blocks.first(where: {
            containsAnchor(nextAnchor, in: $0.text)
        }) else {
            return nil
        }

        // Determine the coordinate direction
        let yIncreasesDownward =
            nextAnchorBlock.centerY > anchorBlock.centerY

        // Find text between the two headings
        let candidates = blocks.filter { block in

            guard block.id != anchorBlock.id,
                  block.id != nextAnchorBlock.id else {
                return false
            }

            if yIncreasesDownward {
                return block.centerY > anchorBlock.centerY
                    && block.centerY < nextAnchorBlock.centerY
            } else {
                return block.centerY < anchorBlock.centerY
                    && block.centerY > nextAnchorBlock.centerY
            }
        }

        // Sort candidates from top to bottom
        let sorted = candidates.sorted { first, second in

            if first.centerY == second.centerY {
                return first.centerX < second.centerX
            }

            return yIncreasesDownward
                ? first.centerY < second.centerY
                : first.centerY > second.centerY
        }

        // Combine recognised text
        let value = sorted
            .map { normalizer.normalize($0.text) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        return value.isEmpty ? nil : value
    }

    // MARK: - Hybrid Extraction

    private func extractQuantity(
        anchor: String,
        from blocks: [RecognizedTextBlock]
    ) -> Int? {

        // Method 1: Combined heading and value

        let pattern = "\\b\(anchor)\\s*[:.]*\\s*(\\d+)\\b(?!\\.\\d)"

        for block in blocks {

            let text = normalizer.normalize(block.text)
            
            guard !normalizer.containsCyrillic(text) else {
                continue
            }

            if let value = extractNumber(
                from: text,
                pattern: pattern
            ), value > 0 {

                return value
            }
            
            
        }

        // Method 2: Separate heading and value

        guard let anchorBlock = blocks.first(where: {
            normalizer.normalize($0.text) == anchor
        }) else {
            return nil
        }
        

        return findQuantityToRight(
            of: anchorBlock,
            in: blocks
        )
    }

    // MARK: - Spatial Matching

    private func findQuantityToRight(
        of anchor: RecognizedTextBlock,
        in blocks: [RecognizedTextBlock]
    ) -> Int? {

        let candidates = blocks.filter { block in

            let text = normalizer.normalize(block.text)

            let isNumeric =
                text.range(
                    of: #"^\d+$"#,
                    options: .regularExpression
                ) != nil

            let isToRight =
                block.centerX > anchor.bounds.maxX

            let verticalDistance =
                abs(block.centerY - anchor.centerY)

            let tolerance =
                max(anchor.height, block.height) * 0.6

            let isSameRow =
                verticalDistance <= tolerance

            return block.id != anchor.id &&
                isNumeric &&
                isToRight &&
                isSameRow
        }

        let nearest = candidates.min { first, second in

            distance(from: anchor, to: first) <
                distance(from: anchor, to: second)
        }

        guard let nearest,
              let value = Int(
                normalizer.normalize(nearest.text)
              ),
              value > 0 else {
            return nil
        }

        return value
    }
    
    // MARK: - Anchor Matching

    private func containsAnchor(
        _ anchor: String,
        in text: String
    ) -> Bool {

        let normalized = normalizer.normalize(text)

        let escapedAnchor =
            NSRegularExpression.escapedPattern(for: anchor)

        let pattern = "\\b\(escapedAnchor)\\b"

        return normalized.range(
            of: pattern,
            options: .regularExpression
        ) != nil
    }

    // MARK: - Distance Calculation

    private func distance(
        from anchor: RecognizedTextBlock,
        to candidate: RecognizedTextBlock
    ) -> CGFloat {

        let dx = candidate.centerX - anchor.centerX
        let dy = candidate.centerY - anchor.centerY

        return sqrt(dx * dx + dy * dy)
    }
    
    // MARK: - Description Cleaning

    private func cleanDescription(_ text: String) -> String {

        var cleaned = text

        // Remove repeated dots from printed writing guides.
        cleaned = cleaned.replacingOccurrences(
            of: #"\.{2,}"#,
            with: " ",
            options: .regularExpression
        )

        // Remove standalone dots and dots after letters.
        cleaned = cleaned.replacingOccurrences(
            of: #"(?<=[A-Za-z])\.(?=\s|$)|(?<!\S)\.(?!\S)"#,
            with: "",
            options: .regularExpression
        )

        // Normalize repeated whitespace.
        cleaned = cleaned.replacingOccurrences(
            of: #"\s+"#,
            with: " ",
            options: .regularExpression
        )

        return cleaned.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
    }

    // MARK: - Regex Helper

    private func extractNumber(
        from text: String,
        pattern: String
    ) -> Int? {

        guard let regex = try? NSRegularExpression(
            pattern: pattern
        ) else {
            return nil
        }

        let range = NSRange(
            text.startIndex..<text.endIndex,
            in: text
        )

        guard let match = regex.firstMatch(
            in: text,
            range: range
        ),
        let valueRange = Range(
            match.range(at: 1),
            in: text
        ) else {
            return nil
        }

        return Int(text[valueRange])
    }
}
