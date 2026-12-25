import Foundation

struct ScanAggregationService {

    // MARK: - Field Observations

    private var itemNumberObservation =
        FieldObservation<String>()

    private var descriptionObservation =
        FieldObservation<String>()

    private var minQtyObservation =
        FieldObservation<Int>()

    private var ctnQtyObservation =
        FieldObservation<Int>()

    private var priceObservation =
        FieldObservation<Double>()

    // MARK: - Observation Tracking

    private var lastObservation: ScannedProduct?

    // MARK: - Aggregation

    mutating func merge(
        incoming: ProductObservation
    ) -> ScannedProduct {

        let product = incoming.product

        // Ignore consecutive identical product values.

        guard product != lastObservation else {

            return currentProduct
        }

        lastObservation = product

        // Text fields currently use unweighted voting.

        itemNumberObservation.observe(
            product.itemNumber
        )

        descriptionObservation.observe(
            product.description
        )

        // Numerical fields use confidence-weighted voting.

        if let confidence = incoming.confidence(
            for: .minQty
        ) {

            minQtyObservation.observe(
                product.minQty,
                confidence: confidence
            )
        }

        if let confidence = incoming.confidence(
            for: .ctnQty
        ) {

            ctnQtyObservation.observe(
                product.ctnQty,
                confidence: confidence
            )
        }

        if let confidence = incoming.confidence(
            for: .price
        ) {

            priceObservation.observe(
                product.price,
                confidence: confidence
            )
        }

        printObservationStatistics()

        return currentProduct
    }

    // MARK: - Aggregated Product

    var currentProduct: ScannedProduct {

        ScannedProduct(

            itemNumber:
                itemNumberObservation.bestValue,

            description:
                descriptionObservation.bestValue,

            minQty:
                minQtyObservation.bestValue,

            ctnQty:
                ctnQtyObservation.bestValue,

            price:
                priceObservation.bestValue
        )
    }

    // MARK: - Debugging

    private func printObservationStatistics() {

        print("""
        ======== WEIGHTED AGGREGATION ========

        MIN QTY:
        Observations: \(minQtyObservation.observations)
        Weighted scores: \(minQtyObservation.weightedObservations)
        Best value: \(String(describing: minQtyObservation.bestValue))
        Agreement: \(minQtyObservation.weightedAgreement)

        CTN QTY:
        Observations: \(ctnQtyObservation.observations)
        Weighted scores: \(ctnQtyObservation.weightedObservations)
        Best value: \(String(describing: ctnQtyObservation.bestValue))
        Agreement: \(ctnQtyObservation.weightedAgreement)

        PRICE:
        Observations: \(priceObservation.observations)
        Weighted scores: \(priceObservation.weightedObservations)
        Best value: \(String(describing: priceObservation.bestValue))
        Agreement: \(priceObservation.weightedAgreement)

        ======================================
        """)
    }

    // MARK: - Reset

    mutating func reset() {

        itemNumberObservation.reset()

        descriptionObservation.reset()

        minQtyObservation.reset()

        ctnQtyObservation.reset()

        priceObservation.reset()

        lastObservation = nil
    }
}
