import SwiftUI
import VisionKit

struct ContentView: View {

    @State private var recognizedText: [RecognizedTextBlock] = []
    // MARK: - UI State

    @State private var showExtractedData = true
    @State private var showOCRDebugging = false
    @State private var showProcessedText = true

    private let sorter = SpatialTextSorter()
    private let extractor = SpatialFieldExtractor()
    private let splitter = TextBlockSplitter()

    // MARK: - Computed Properties

    private var sortedText: [RecognizedTextBlock] {
        sorter.sort(recognizedText)
    }
    
    private var processedText: [RecognizedTextBlock] {
        sorter.sort(splitter.split(recognizedText))
    }
    
    private var itemNumber: String? {
        extractor.extractItemNumber(from: processedText)
    }

    private var productDescription: String? {
        extractor.extractDescription(from: processedText)
    }

    private var minQty: Int? {
        extractor.extractMinQty(from: processedText)
    }

    private var ctnQty: Int? {
        extractor.extractCtnQty(from: processedText)
    }

    private var price: Double? {
        extractor.extractPrice(from: processedText)
    }
    
    

    // MARK: - Main View

    var body: some View {

        VStack(spacing: 16) {

            Text("Label Scanner")
                .font(.largeTitle)
                .bold()

            cameraPreview

            ScrollView {

                VStack(spacing: 16) {

                    extractedDataSection

                    ocrDebuggingSection

                }
                .padding(.bottom, 16)
            }
            .frame(maxHeight: .infinity)
            .scrollIndicators(.visible)

        }
        .padding()
    }
    
    // MARK: - Collapsible Extracted Data

    private var extractedDataSection: some View {

        GroupBox {

            DisclosureGroup(
                isExpanded: $showExtractedData
            ) {

                extractedDataView
                    .padding(.top, 12)

            } label: {

                Text("Extracted Data")
                    .font(.headline)
                    .foregroundStyle(.primary)

            }

        }

    }
    
    // MARK: - Collapsible OCR Debugging

    private var ocrDebuggingSection: some View {

        GroupBox {

            DisclosureGroup(
                isExpanded: $showOCRDebugging
            ) {

                VStack(alignment: .leading, spacing: 12) {

                    Picker(
                        "Text Mode",
                        selection: $showProcessedText
                    ) {

                        Text("Raw").tag(false)

                        Text("Processed").tag(true)

                    }
                    .pickerStyle(.segmented)

                    recognizedTextView

                }
                .padding(.top, 12)

            } label: {

                Text("OCR Debugging")
                    .font(.headline)
                    .foregroundStyle(.primary)

            }

        }

    }

    // Camera Preview

    private var cameraPreview: some View {

        Group {
            if DataScannerViewController.isSupported &&
                DataScannerViewController.isAvailable {

                LiveScannerView(
                    recognizedText: $recognizedText
                )
                .frame(height: 240)
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )

            } else {

                Text("Live scanner is unavailable.")
                    .foregroundStyle(.red)
            }
        }
    }

    // MARK: - Extracted Product Data

    private var extractedDataView: some View {

        VStack(alignment: .leading, spacing: 12) {

            LabeledContent(
                "ITEM NUMBER",
                value: itemNumber ?? "Not detected"
            )

            Divider()

            LabeledContent(
                "DESCRIPTION",
                value: productDescription ?? "Not detected"
            )

            Divider()

            LabeledContent(
                "MIN QTY",
                value: minQty.map { String($0) }
                    ?? "Not detected"
            )

            LabeledContent(
                "CTN QTY",
                value: ctnQty.map { String($0) }
                    ?? "Not detected"
            )

            Divider()

            LabeledContent(
                "PRICE",
                value: price.map {
                    String(format: "%.2f", $0)
                } ?? "Not detected"
            )

        }
        .font(.subheadline)

    }
    
    // MARK: - OCR Debugging View

    private var recognizedTextView: some View {

        LazyVStack(alignment: .leading, spacing: 10) {

            ForEach(
                showProcessedText ? processedText : sortedText
            ) { block in

                VStack(alignment: .leading, spacing: 4) {

                    Text(block.text)
                        .font(.headline)
                        .textSelection(.enabled)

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

#Preview {
    ContentView()
    
}
