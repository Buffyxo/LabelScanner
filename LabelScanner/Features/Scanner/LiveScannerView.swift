import SwiftUI
import VisionKit

struct LiveScannerView: UIViewControllerRepresentable {

    @Binding var recognizedText: [RecognizedTextBlock]

    func makeUIViewController(
        context: Context
    ) -> DataScannerViewController {

        let scanner = DataScannerViewController(
            recognizedDataTypes: [
                .text(languages: ["en-US"])
            ],
            qualityLevel: .accurate,
            recognizesMultipleItems: true,
            isHighFrameRateTrackingEnabled: true,
            isHighlightingEnabled: true
        )

        scanner.delegate = context.coordinator

        return scanner
    }

    func updateUIViewController(
        _ scanner: DataScannerViewController,
        context: Context
    ) {
        if !scanner.isScanning {
            do {
                try scanner.startScanning()
            } catch {
                print("Scanning failed: \(error)")
            }
        }
    }

    static func dismantleUIViewController(
        _ scanner: DataScannerViewController,
        coordinator: Coordinator
    ) {
        scanner.stopScanning()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject,
                       DataScannerViewControllerDelegate {

        var parent: LiveScannerView

        init(_ parent: LiveScannerView) {
            self.parent = parent
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didAdd addedItems: [RecognizedItem],
            allItems: [RecognizedItem]
        ) {
            updateText(from: allItems)
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didUpdate updatedItems: [RecognizedItem],
            allItems: [RecognizedItem]
        ) {
            updateText(from: allItems)
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didRemove removedItems: [RecognizedItem],
            allItems: [RecognizedItem]
        ) {
            updateText(from: allItems)
        }

        private func updateText(
            from items: [RecognizedItem]
        ) {
            parent.recognizedText = items.compactMap { item in

                guard case .text(let text) = item else {
                    return nil
                }

                let points = [
                    text.bounds.topLeft,
                    text.bounds.topRight,
                    text.bounds.bottomLeft,
                    text.bounds.bottomRight
                ]

                let minX = points.map(\.x).min() ?? 0
                let maxX = points.map(\.x).max() ?? 0

                let minY = points.map(\.y).min() ?? 0
                let maxY = points.map(\.y).max() ?? 0

                let bounds = CGRect(
                    x: minX,
                    y: minY,
                    width: maxX - minX,
                    height: maxY - minY
                )

                return RecognizedTextBlock(
                    id: text.id,
                    text: text.transcript,
                    bounds: bounds
                )
            }
        }
    }
}
