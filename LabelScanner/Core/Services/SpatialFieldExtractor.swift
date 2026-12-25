import Foundation
import CoreGraphics

struct SpatialFieldExtractor {

    private let normalizer = TextNormalizer()
    private let correctionService = OCRCorrectionService()
    private let priceParser = PriceParser()
    
    private let numericalFields: [ProductField] = [
        .minQty,
        .ctnQty,
        .price
    ]
    
    // MARK: - Confidence Configuration

    private let minimumSpatialConfidence: Double = 0.5

    private let inlineMatchConfidence: Double = 0.95
    
    // MARK: - Public Extraction Methods
    
    
    func extractProduct(
        from blocks: [RecognizedTextBlock]
    ) -> ProductObservation {

        let matches = extractNumericalMatches(
            from: blocks
        )

        let assignedIDs = Set(
            matches.values.flatMap {
                $0.sourceBlockIDs
            }
        )

        // Preserve headings for vertical boundary detection.

        let descriptionBlocks = blocks.filter { block in

            if !assignedIDs.contains(block.id) {

                return true
            }

            return numericalFields.contains { field in

                containsAnchor(
                    field.rawValue,
                    in: block.text
                )
            }
        }

        let product = ScannedProduct(

            itemNumber:
                extractItemNumber(from: blocks),

            description:
                extractDescription(from: descriptionBlocks),

            minQty:
                matches[.minQty].flatMap {
                    Int($0.value)
                },

            ctnQty:
                matches[.ctnQty].flatMap {
                    Int($0.value)
                },

            price:
                matches[.price].flatMap {
                    priceParser.parse($0.value)
                }
        )

        return ProductObservation(
            product: product,
            matches: matches
        )
    }

    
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
    
    // MARK: - Inline Field Matching

    private func extractInlineMatch(
        for field: ProductField,
        from block: RecognizedTextBlock
    ) -> FieldMatch? {

        let text = normalizer.normalize(block.text)

        guard text.hasPrefix(field.rawValue) else {
            return nil
        }

        var value = String(
            text.dropFirst(field.rawValue.count)
        )
        .trimmingCharacters(in: .whitespacesAndNewlines)

        // Remove heading separators and dotted guides.
        value = value.replacingOccurrences(
            of: #"^(?:[:\s]+|\.+(?=\.)|\.(?=\s))+"#,
            with: "",
            options: .regularExpression
        )
        .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !value.isEmpty else {
            return nil
        }

        guard isValidNumericalValue(
            value,
            for: field
        ) else {
            return nil
        }

        print("""
        ======== INLINE MATCH DEBUG ========
        Field: \(field.rawValue)
        Original text: \(block.text)
        Extracted value: \(value)
        Confidence: \(inlineMatchConfidence)
        ====================================
        """)
        
        return FieldMatch(
            field: field,
            value: value,
            sourceBlockIDs: [block.id],
            confidence: inlineMatchConfidence
        )

    }
    
    // MARK: - Numerical Field Validation

    private func isValidNumericalValue(
        _ value: String,
        for field: ProductField
    ) -> Bool {

        switch field {

        case .minQty, .ctnQty:

            guard let quantity = Int(value) else {
                return false
            }

            return quantity > 0

        case .price:

            return priceParser.parse(value) != nil

        default:

            return false

        }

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
    
    private func findAnchor(
        for field: ProductField,
        in blocks: [RecognizedTextBlock]
    ) -> RecognizedTextBlock? {

        blocks.first { block in

            let text = normalizer.normalize(block.text)

            return text == field.rawValue
                || text.hasPrefix(field.rawValue + " ")
                || text.hasPrefix(field.rawValue + ":")
                || text.hasPrefix(field.rawValue + ".")

        }

    }
    
    // MARK: - Spatial Field Matching

    
    private func extractSpatialMatch(
        for field: ProductField,
        anchor: RecognizedTextBlock,
        anchors: [ProductField: RecognizedTextBlock],
        from blocks: [RecognizedTextBlock],
        excluding assignedIDs: Set<UUID>
    ) -> FieldMatch? {

        let candidates = blocks.compactMap { block -> FieldMatch? in

            guard block.id != anchor.id,
                  !assignedIDs.contains(block.id) else {

                return nil
            }

            let text = normalizer.normalize(block.text)

            guard isValidNumericalValue(
                text,
                for: field
            ) else {

                return nil
            }

            let verticalDistance = rowDistance(
                from: anchor,
                to: block
            )

            let tolerance = rowTolerance(
                for: anchor,
                candidate: block
            )

            let isToRight = isRightOfAnchor(
                block,
                anchor: anchor
            )

            let closestField = closestNumericalField(
                to: block,
                anchors: anchors
            )

            let confidence = spatialConfidence(
                from: anchor,
                to: block
            )

            let accepted =
                isToRight
                && verticalDistance <= tolerance
                && closestField == field
                && confidence >= minimumSpatialConfidence

            // MARK: - Confidence Debugging

            print("""
            ======== CONFIDENCE DEBUG ========
            Field: \(field.rawValue)
            Candidate: \(text)
            Row distance: \(verticalDistance)
            Tolerance: \(tolerance)
            Closest field: \(closestField?.rawValue ?? "NONE")
            Confidence: \(String(format: "%.2f", confidence * 100))%
            Accepted: \(accepted)
            ==================================
            """)

            guard accepted else {

                return nil
            }

            return FieldMatch(
                field: field,
                value: text,
                sourceBlockIDs: [block.id],
                confidence: confidence
            )
        }

        return candidates.max {

            $0.confidence < $1.confidence
        }
    }

    
    // MARK: - Spatial Position Validation
    
    
    private func spatialConfidence(
        from anchor: RecognizedTextBlock,
        to candidate: RecognizedTextBlock
    ) -> Double {

        let distance = rowDistance(
            from: anchor,
            to: candidate
        )

        let tolerance = rowTolerance(
            for: anchor,
            candidate: candidate
        )

        guard tolerance > 0,
              tolerance.isFinite,
              distance.isFinite else {

            return 0
        }

        let confidence = 1.0 - Double(
            distance / tolerance
        )

        return min(1.0, max(0.0, confidence))
    }

    private func isRightOfAnchor(
        _ block: RecognizedTextBlock,
        anchor: RecognizedTextBlock
    ) -> Bool {

        anchor.geometry.horizontalOffset(
            to: block.geometry.center
        ) > 0
    }
    
    private func rowDistance(
        from anchor: RecognizedTextBlock,
        to candidate: RecognizedTextBlock
    ) -> CGFloat {

        abs(
            anchor.geometry.verticalOffset(
                to: candidate.geometry.center
            )
        )
    }

    private func rowTolerance(
        for anchor: RecognizedTextBlock,
        candidate: RecognizedTextBlock
    ) -> CGFloat {

        max(
            anchor.geometry.orientedHeight,
            candidate.geometry.orientedHeight
        ) * 0.8
    }
    
    // MARK: - Numerical Row Ownership

    private func closestNumericalField(
        to block: RecognizedTextBlock,
        anchors: [ProductField: RecognizedTextBlock]
    ) -> ProductField? {

        let candidates = anchors.filter { entry in

            let anchor = entry.value

            return block.id != anchor.id
                && isRightOfAnchor(
                    block,
                    anchor: anchor
                )
        }

        return candidates.min { first, second in

            rowDistance(
                from: first.value,
                to: block
            )
            <
            rowDistance(
                from: second.value,
                to: block
            )

        }?.key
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
    
    // MARK: - Numerical Field Extraction

    private func extractNumericalMatches(
        from blocks: [RecognizedTextBlock]
    ) -> [ProductField: FieldMatch] {

        var anchors: [ProductField: RecognizedTextBlock] = [:]

        var matches: [ProductField: FieldMatch] = [:]

        var assignedIDs: Set<UUID> = []

        // Locate all numerical headings first.

        for field in numericalFields {

            if let anchor = findAnchor(
                for: field,
                in: blocks
            ) {
                anchors[field] = anchor
            }

        }
        
        if let priceAnchor = anchors[.price] {

            print("PRICE ANCHOR FOUND: \(priceAnchor.text)")

        } else {

            print("PRICE ANCHOR NOT FOUND")

        }

        // Extract inline values first.

        for field in numericalFields {

            guard let anchor = anchors[field],
                  !assignedIDs.contains(anchor.id) else {
                continue
            }

            if let match = extractInlineMatch(
                for: field,
                from: anchor
            ) {

                matches[field] = match

                assignedIDs.formUnion(
                    match.sourceBlockIDs
                )

            }

        }

        // Extract remaining spatial values.

        for field in numericalFields {

            guard matches[field] == nil,
                  let anchor = anchors[field] else {
                continue
            }

            if let match = extractSpatialMatch(
                for: field,
                anchor: anchor,
                anchors: anchors,
                from: blocks,
                excluding: assignedIDs
            ) {

                matches[field] = match

                assignedIDs.formUnion(
                    match.sourceBlockIDs
                )

            }

        }

        return matches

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
