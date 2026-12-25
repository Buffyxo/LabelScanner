
import Foundation
import CoreGraphics

struct TextGeometry: Equatable {

    let topLeft: CGPoint
    let topRight: CGPoint
    let bottomLeft: CGPoint
    let bottomRight: CGPoint

    // MARK: - Bounding Rectangle

    var bounds: CGRect {

        let points = [
            topLeft,
            topRight,
            bottomLeft,
            bottomRight
        ]

        let minX = points.map(\.x).min() ?? 0
        let maxX = points.map(\.x).max() ?? 0
        let minY = points.map(\.y).min() ?? 0
        let maxY = points.map(\.y).max() ?? 0

        return CGRect(
            x: minX,
            y: minY,
            width: maxX - minX,
            height: maxY - minY
        )
    }

    // MARK: - Centre Point

    var center: CGPoint {

        CGPoint(
            x: (
                topLeft.x + topRight.x +
                bottomLeft.x + bottomRight.x
            ) / 4,

            y: (
                topLeft.y + topRight.y +
                bottomLeft.y + bottomRight.y
            ) / 4
        )
    }

    // MARK: - Orientation

    var angle: CGFloat {

        let dx = topRight.x - topLeft.x
        let dy = topRight.y - topLeft.y

        return atan2(dy, dx)
    }

    var angleDegrees: CGFloat {

        angle * 180 / .pi
    }

    // MARK: - Line Geometry

    func slice(
        from start: CGFloat,
        to end: CGFloat
    ) -> TextGeometry {

        TextGeometry(
            topLeft: interpolate(
                from: topLeft,
                to: bottomLeft,
                fraction: start
            ),

            topRight: interpolate(
                from: topRight,
                to: bottomRight,
                fraction: start
            ),

            bottomLeft: interpolate(
                from: topLeft,
                to: bottomLeft,
                fraction: end
            ),

            bottomRight: interpolate(
                from: topRight,
                to: bottomRight,
                fraction: end
            )
        )
    }
    
    // MARK: - Local Coordinate Projection

    func horizontalOffset(to point: CGPoint) -> CGFloat {

        let dx = point.x - center.x
        let dy = point.y - center.y

        return dx * cos(angle) + dy * sin(angle)
    }

    func verticalOffset(to point: CGPoint) -> CGFloat {

        let dx = point.x - center.x
        let dy = point.y - center.y

        return -dx * sin(angle) + dy * cos(angle)
    }
    
    // MARK: - Oriented Dimensions

    var orientedHeight: CGFloat {

        let leftHeight = hypot(
            bottomLeft.x - topLeft.x,
            bottomLeft.y - topLeft.y
        )

        let rightHeight = hypot(
            bottomRight.x - topRight.x,
            bottomRight.y - topRight.y
        )

        return (leftHeight + rightHeight) / 2
    }

    // MARK: - Interpolation

    private func interpolate(
        from start: CGPoint,
        to end: CGPoint,
        fraction: CGFloat
    ) -> CGPoint {

        CGPoint(
            x: start.x + (end.x - start.x) * fraction,
            y: start.y + (end.y - start.y) * fraction
        )
    }
}
