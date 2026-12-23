import Foundation
import CoreGraphics

struct RecognizedTextBlock: Identifiable, Equatable {

    let id: UUID
    let text: String
    let bounds: CGRect

    var centerX: CGFloat {
        bounds.midX
    }

    var centerY: CGFloat {
        bounds.midY
    }

    var width: CGFloat {
        bounds.width
    }

    var height: CGFloat {
        bounds.height
    }
}
