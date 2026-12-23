import Foundation
import CoreGraphics

struct TextBlockSplitter {

    func split(
        _ blocks: [RecognizedTextBlock]
    ) -> [RecognizedTextBlock] {

        blocks.flatMap { block in
            splitBlock(block)
        }
    }

    private func splitBlock(
        _ block: RecognizedTextBlock
    ) -> [RecognizedTextBlock] {

        let lines = block.text
            .components(separatedBy: .newlines)
            .map {
                $0.trimmingCharacters(in: .whitespaces)
            }

        guard lines.count > 1 else {
            return [block]
        }

        let lineHeight = block.bounds.height
            / CGFloat(lines.count)

        return lines.enumerated().compactMap { index, line in

            guard !line.isEmpty else {
                return nil
            }

            let bounds = CGRect(
                x: block.bounds.minX,
                y: block.bounds.minY
                    + CGFloat(index) * lineHeight,
                width: block.bounds.width,
                height: lineHeight
            )

            return RecognizedTextBlock(
                id: UUID(),
                text: line,
                bounds: bounds
            )
        }
    }
}
