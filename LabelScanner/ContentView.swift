import SwiftUI
import VisionKit

struct ContentView: View {

    @State private var recognizedText: [RecognizedTextBlock] = []
    @State private var processedText: [RecognizedTextBlock] = []
    @State private var scannedProduct = ScannedProduct()

    private let aggregator = ScanAggregationService()
    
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

    private var itemNumber: String? {
        scannedProduct.itemNumber
    }

    private var productDescription: String? {
        scannedProduct.description
    }

    private var minQty: Int? {
        scannedProduct.minQty
    }

    private var ctnQty: Int? {
        scannedProduct.ctnQty
    }

    private var price: Double? {
        scannedProduct.price
    }
    
    

    // MARK: - Main View

    var body: some View {

        VStack(spacing: 16) {

            Text("Label Scanner")
                .font(.largeTitle)
                .bold()

            cameraPreview
            
            VStack(alignment: .leading, spacing: 6) {

                HStack {

                    Text(
                        scannedProduct.isComplete
                            ? "Scan Complete"
                            : "Scanning..."
                    )
                    .font(.headline)

                    Spacer()

                    Text(
                        "\(scannedProduct.detectedFieldCount)/5"
                    )
                    .font(.caption)

                }

                ProgressView(value: scannedProduct.progress)
                    .tint(
                        scannedProduct.isComplete
                            ? .green
                            : .blue
                    )

            }
            
            Button {

                scannedProduct = ScannedProduct()

            } label: {

                Label(
                    "Reset Scan",
                    systemImage: "arrow.counterclockwise"
                )
                .frame(maxWidth: .infinity)

            }
            .buttonStyle(.bordered)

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
        .onChange(of: recognizedText) { _, _ in
            processRecognizedText()
        }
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
    
    // MARK: - OCR Processing

    private func processRecognizedText() {

        let splitBlocks = splitter.split(recognizedText)

        processedText = sorter.sort(splitBlocks)

        let incoming = ScannedProduct(

            itemNumber:
                extractor.extractItemNumber(from: processedText),

            description:
                extractor.extractDescription(from: processedText),

            minQty:
                extractor.extractMinQty(from: processedText),

            ctnQty:
                extractor.extractCtnQty(from: processedText),

            price:
                extractor.extractPrice(from: processedText)

        )

        // Reject a different recognised product.
        if let currentID = scannedProduct.itemNumber,
           let incomingID = incoming.itemNumber,
           currentID != incomingID {

            return

        }

        scannedProduct = aggregator.merge(
            current: scannedProduct,
            incoming: incoming
        )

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
