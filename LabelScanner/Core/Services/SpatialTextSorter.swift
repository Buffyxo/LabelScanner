import Foundation
import CoreGraphics

struct SpatialTextSorter {

    func sort(
        _ blocks: [RecognizedTextBlock]
    ) -> [RecognizedTextBlock] {

        guard !blocks.isEmpty else {
            return []
        }

        let averageHeight =
            blocks.map(\.height).reduce(0, +)
            / CGFloat(blocks.count)

        let tolerance = averageHeight * 0.5

        let verticalOrder = blocks.sorted {
            $0.centerY < $1.centerY
        }

        var rows: [[RecognizedTextBlock]] = []

        for block in verticalOrder {

            if let lastRow = rows.last,
               let first = lastRow.first,
               abs(first.centerY - block.centerY)
                    <= tolerance {

                rows[rows.count - 1].append(block)

            } else {

                rows.append([block])
            }
        }

        return rows.flatMap { row in

            row.sorted {
                $0.centerX < $1.centerX
            }
        }
    }
}
