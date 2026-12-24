
import Foundation

struct ProductObservation {

    // MARK: - Extracted Product

    let product: ScannedProduct

    // MARK: - Field Evidence

    let matches: [ProductField: FieldMatch]

    // MARK: - Confidence Retrieval

    func confidence(
        for field: ProductField
    ) -> Double? {

        matches[field]?.confidence
    }

    // MARK: - Source Block Retrieval

    func sourceBlockIDs(
        for field: ProductField
    ) -> Set<UUID> {

        matches[field]?.sourceBlockIDs ?? []
    }
}
