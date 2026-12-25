
import Foundation
import CoreGraphics

struct RecognizedTextBlock: Identifiable, Equatable {

    let id: UUID

    let text: String

    let geometry: TextGeometry

    // MARK: - Bounding Rectangle

    var bounds: CGRect {

        geometry.bounds
    }

    // MARK: - Position

    var centerX: CGFloat {

        geometry.center.x
    }

    var centerY: CGFloat {

        geometry.center.y
    }

    // MARK: - Dimensions

    var width: CGFloat {

        bounds.width
    }

    var height: CGFloat {

        bounds.height
    }

    // MARK: - Orientation

    var angle: CGFloat {

        geometry.angle
    }

    var angleDegrees: CGFloat {

        geometry.angleDegrees
    }
}
