import UIKit
import CoreImage
import UIKit

enum ImagePreprocessingMode: String, CaseIterable, Identifiable {

    case original = "Original"
    case grayscale = "Grayscale"
    case enhancedContrast = "Enhanced Contrast"
    case upscaled = "Upscaled"
    case combined = "Combined"

    var id: String {
        rawValue
    }
}

final class ImagePreprocessingService {

    private let context = CIContext()
    
    
    // MARK: - Grayscale

   func grayscale(_ image: UIImage) -> UIImage {

       applyColorControls(
           to: image,
           saturation: 0,
           contrast: 1.0
       )
   }

   // MARK: - Contrast Enhancement

   func enhanceContrast(
       _ image: UIImage,
       contrast: Double = 1.5
   ) -> UIImage {

       applyColorControls(
           to: image,
           saturation: 1.0,
           contrast: contrast
       )
   }

   // MARK: - Color Controls

   private func applyColorControls(
       to image: UIImage,
       saturation: Double,
       contrast: Double
   ) -> UIImage {

       let normalized = normalizeOrientation(image)

       guard let cgImage = normalized.cgImage else {
           return image
       }

       let inputImage = CIImage(cgImage: cgImage)

       let outputImage = inputImage.applyingFilter(
           "CIColorControls",
           parameters: [
               kCIInputSaturationKey: saturation,
               kCIInputContrastKey: contrast,
               kCIInputBrightnessKey: 0.0
           ]
       )

       guard let processedImage = context.createCGImage(
           outputImage,
           from: outputImage.extent
       ) else {
           return image
       }

       return UIImage(
           cgImage: processedImage,
           scale: normalized.scale,
           orientation: .up
       )
   }

    
    // MARK: - Image Upscaling

    func upscale(
        _ image: UIImage,
        factor: CGFloat = 2.0
    ) -> UIImage {

        let normalized = normalizeOrientation(image)

        guard let cgImage = normalized.cgImage,
              factor.isFinite,
              factor > 0 else {

            return image
        }

        let inputImage = CIImage(cgImage: cgImage)

        let outputImage = inputImage.applyingFilter(
            "CILanczosScaleTransform",
            parameters: [
                kCIInputScaleKey: factor,
                kCIInputAspectRatioKey: 1.0
            ]
        )

        guard let scaledImage = context.createCGImage(
            outputImage,
            from: outputImage.extent.integral
        ) else {

            return image
        }

        return UIImage(
            cgImage: scaledImage,
            scale: normalized.scale,
            orientation: .up
        )
    }

    
    // MARK: - Preprocessing Pipeline

    func preprocess(
        _ image: UIImage,
        mode: ImagePreprocessingMode
    ) -> UIImage {

        switch mode {

        case .original:

            return normalizeOrientation(image)

        case .grayscale:

            return grayscale(image)

        case .enhancedContrast:

            return enhanceContrast(image)

        case .upscaled:

            return upscale(image)

        case .combined:

            let grayImage = grayscale(image)

            let contrastImage = enhanceContrast(
                grayImage
            )

            return upscale(contrastImage)
        }
    }

    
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
