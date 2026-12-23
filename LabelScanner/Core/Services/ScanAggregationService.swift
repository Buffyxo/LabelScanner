import Foundation

struct ScanAggregationService {

    func merge(
        current: ScannedProduct,
        incoming: ScannedProduct
    ) -> ScannedProduct {

        ScannedProduct(

            itemNumber:
                current.itemNumber ?? incoming.itemNumber,

            description:
                current.description ?? incoming.description,

            minQty:
                current.minQty ?? incoming.minQty,

            ctnQty:
                current.ctnQty ?? incoming.ctnQty,

            price:
                current.price ?? incoming.price

        )

    }

}
