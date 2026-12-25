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

                $0.trimmingCharacters(
                    in: .whitespaces
                )
            }

        guard lines.count > 1 else {

            return [block]
        }

        let lineCount = CGFloat(lines.count)

        return lines.enumerated().compactMap { index, line in

            guard !line.isEmpty else {

                return nil
            }

            let start = CGFloat(index) / lineCount

            let end = CGFloat(index + 1) / lineCount

            let geometry = block.geometry.slice(
                from: start,
                to: end
            )

            return RecognizedTextBlock(

                id: UUID(),

                text: line,

                geometry: geometry
            )
        }
    }
}
