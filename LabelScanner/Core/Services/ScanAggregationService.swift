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
        incoming: ScannedProduct
    ) -> ScannedProduct {

        // Ignore consecutive identical extraction results.

        guard incoming != lastObservation else {
            return currentProduct
        }

        lastObservation = incoming

        itemNumberObservation.observe(
            incoming.itemNumber
        )

        descriptionObservation.observe(
            incoming.description
        )

        minQtyObservation.observe(
            incoming.minQty
        )

        ctnQtyObservation.observe(
            incoming.ctnQty
        )

        priceObservation.observe(
            incoming.price
        )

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
