import Foundation

struct ScannedProduct: Equatable {

    var itemNumber: String?
    var description: String?
    var minQty: Int?
    var ctnQty: Int?
    var price: Double?

    // MARK: - Scan Status

    var detectedFieldCount: Int {

        var count = 0

        if itemNumber != nil { count += 1 }
        if description != nil { count += 1 }
        if minQty != nil { count += 1 }
        if ctnQty != nil { count += 1 }
        if price != nil { count += 1 }

        return count

    }

    var isComplete: Bool {
        detectedFieldCount == 5
    }

    var progress: Double {
        Double(detectedFieldCount) / 5.0
    }

}
