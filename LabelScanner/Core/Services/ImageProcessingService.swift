
import UIKit

final class ImagePreprocessingService {

    // MARK: - Orientation Normalization

    func normalizeOrientation(
        _ image: UIImage
    ) -> UIImage {

        if image.imageOrientation == .up,
           image.cgImage != nil {

            return image
        }

        let format = UIGraphicsImageRendererFormat()

        format.scale = image.scale

        let renderer = UIGraphicsImageRenderer(
            size: image.size,
            format: format
        )

        return renderer.image { _ in

            image.draw(
                in: CGRect(
                    origin: .zero,
                    size: image.size
                )
            )
        }
    }

    // MARK: - Image Cropping

    func crop(
        _ image: UIImage,
        to normalizedRect: CGRect
    ) -> UIImage? {

        let normalizedImage =
            normalizeOrientation(image)

        guard let cgImage = normalizedImage.cgImage else {

            return nil
        }

        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)

        let cropRect = CGRect(
            x: normalizedRect.minX * width,
            y: normalizedRect.minY * height,
            width: normalizedRect.width * width,
            height: normalizedRect.height * height
        )

        let imageBounds = CGRect(
            x: 0,
            y: 0,
            width: width,
            height: height
        )

        let safeRect = cropRect.integral
            .intersection(imageBounds)

        guard !safeRect.isNull,
              !safeRect.isEmpty,
              let croppedImage = cgImage.cropping(
                to: safeRect
              ) else {

            return nil
        }

        return UIImage(cgImage: croppedImage)
    }
}
