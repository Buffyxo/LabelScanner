import Foundation
import CoreGraphics

struct SpatialFieldExtractor {

    private let normalizer = TextNormalizer()

    // MARK: - Public Extraction Methods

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

    // MARK: - Distance Calculation

    private func distance(
        from anchor: RecognizedTextBlock,
        to candidate: RecognizedTextBlock
    ) -> CGFloat {

        let dx = candidate.centerX - anchor.centerX
        let dy = candidate.centerY - anchor.centerY

        return sqrt(dx * dx + dy * dy)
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
