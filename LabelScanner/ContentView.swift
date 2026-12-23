import SwiftUI
import VisionKit

struct ContentView: View {

    @State private var recognizedText: [RecognizedTextBlock] = []

    private let sorter = SpatialTextSorter()
    private let extractor = SpatialFieldExtractor()
    private let splitter = TextBlockSplitter()

    // MARK: - Computed Properties

    private var sortedText: [RecognizedTextBlock] {
        sorter.sort(recognizedText)
    }

    private var minQty: Int? {
        extractor.extractMinQty(from: processedText)
    }

    private var ctnQty: Int? {
        extractor.extractCtnQty(from: processedText)
    }
    
    private var processedText: [RecognizedTextBlock] {
        splitter.split(recognizedText)
    }

    // MARK: - Main View

    var body: some View {

        VStack(spacing: 16) {

            Text("Label Scanner")
                .font(.largeTitle)
                .bold()
            
            Text(
                DataScannerViewController
                    .supportedTextRecognitionLanguages
                    .joined(separator: ", ")
            )
            .font(.caption)

            cameraPreview

            extractedDataView

            Text("Recognised Text")
                .font(.headline)

            recognizedTextView
        }
        .padding()
    }

    // Camera Preview

    private var cameraPreview: some View {

        Group {
            if DataScannerViewController.isSupported &&
                DataScannerViewController.isAvailable {

                LiveScannerView(
                    recognizedText: $recognizedText
                )
                .frame(height: 300)
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )

            } else {

                Text("Live scanner is unavailable.")
                    .foregroundStyle(.red)
            }
        }
    }

    // Extracted Product Data

    private var extractedDataView: some View {

        GroupBox("Extracted Data") {

            VStack(alignment: .leading, spacing: 10) {

                LabeledContent(
                    "Min Qty",
                    value: minQty.map { String($0) }
                        ?? "Not detected"
                )

                LabeledContent(
                    "Ctn Qty",
                    value: ctnQty.map { String($0) }
                        ?? "Not detected"
                )
            }
        }
    }

    // OCR Debugging View

    private var recognizedTextView: some View {

        ScrollView {

            VStack(alignment: .leading, spacing: 10) {

                ForEach(sortedText) { block in

                    VStack(alignment: .leading, spacing: 4) {

                        Text(block.text)
                            .font(.headline)

                        Text(
                            "X: \(Int(block.bounds.minX)) " +
                            "Y: \(Int(block.bounds.minY))"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        Text(
                            "Width: \(Int(block.width)) " +
                            "Height: \(Int(block.height))"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )

                    Divider()
                }
            }
        }
    }
}

#Preview {
    ContentView()
    
}
