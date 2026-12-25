import Foundation

struct FieldMatch {

    let field: ProductField

    let value: String

    let sourceBlockIDs: Set<UUID>

    let confidence: Double
}
