
import Vision
import UIKit

final class OCRService {

    // MARK: - Dependencies

    private let imagePreprocessor =
        ImagePreprocessingService()

    // MARK: - Basic Text Recognition

    func recognizeText(
        in image: UIImage
    ) throws -> [String] {

        try recognizeObservations(in: image)
            .observations
            .compactMap { observation in

                observation.topCandidates(1)
                    .first?.string
            }
    }

    // MARK: - Spatial Text Recognition

    func recognizeTextBlocks(
        in image: UIImage
    ) throws -> [RecognizedTextBlock] {

        let result = try recognizeObservations(
            in: image
        )

        return result.observations.compactMap {
            observation in

            guard let candidate =
                observation.topCandidates(1).first
            else {
                return nil
            }

            let geometry = TextGeometry(

                topLeft: convertPoint(
                    observation.topLeft,
                    imageSize: result.imageSize
                ),

                topRight: convertPoint(
                    observation.topRight,
                    imageSize: result.imageSize
                ),

                bottomLeft: convertPoint(
                    observation.bottomLeft,
                    imageSize: result.imageSize
                ),

                bottomRight: convertPoint(
                    observation.bottomRight,
                    imageSize: result.imageSize
                )
            )

            print("""
            ======== STATIC SPATIAL OCR ========

            Text: \(candidate.string)
            OCR Confidence: \(candidate.confidence)

            ====================================
            """)

            return RecognizedTextBlock(

                id: UUID(),

                text: candidate.string,

                geometry: geometry
            )
        }
    }

    // MARK: - Vision Recognition Request

    private func recognizeObservations(
        in image: UIImage
    ) throws -> (
        observations: [VNRecognizedTextObservation],
        imageSize: CGSize
    ) {

        let normalizedImage =
            imagePreprocessor.normalizeOrientation(image)

        guard let cgImage = normalizedImage.cgImage else {

            throw OCRError.invalidImage
        }

        let request = VNRecognizeTextRequest()

        request.recognitionLevel = .accurate

        request.recognitionLanguages = ["en-US"]

        request.automaticallyDetectsLanguage = false

        request.usesLanguageCorrection = false

        let handler = VNImageRequestHandler(

            cgImage: cgImage,

            options: [:]
        )

        try handler.perform([request])

        let imageSize = CGSize(

            width: CGFloat(cgImage.width),

            height: CGFloat(cgImage.height)
        )

        return (

            observations: request.results ?? [],

            imageSize: imageSize
        )
    }

    // MARK: - Coordinate Conversion

    private func convertPoint(
        _ point: CGPoint,
        imageSize: CGSize
    ) -> CGPoint {

        CGPoint(

            x: point.x * imageSize.width,

            y: (1.0 - point.y) * imageSize.height
        )
    }
}

enum OCRError: Error {

    case invalidImage
}
