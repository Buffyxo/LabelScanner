import SwiftUI
import VisionKit

struct LiveScannerView: UIViewControllerRepresentable {

    @Binding var recognizedText: [String]

    func makeUIViewController(
        context: Context
    ) -> DataScannerViewController {

        let scanner = DataScannerViewController(
            recognizedDataTypes: [
                .text()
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

                if case .text(let text) = item {
                    return text.transcript
                }

                return nil
            }
        }
    }
}
