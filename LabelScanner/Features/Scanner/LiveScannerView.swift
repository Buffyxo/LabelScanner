import SwiftUI
import VisionKit

struct LiveScannerView: UIViewControllerRepresentable {

    @Binding var recognizedText: [RecognizedTextBlock]
    
    let scannerController: ScannerController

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

        scannerController.scanner = scanner
        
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

        if coordinator.parent.scannerController.scanner === scanner {

            coordinator.parent.scannerController.scanner = nil
        }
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

                let geometry = TextGeometry(

                    topLeft: text.bounds.topLeft,

                    topRight: text.bounds.topRight,

                    bottomLeft: text.bounds.bottomLeft,

                    bottomRight: text.bounds.bottomRight
                )

                return RecognizedTextBlock(

                    id: text.id,

                    text: text.transcript,

                    geometry: geometry
                )
            }
        }
    }
}
