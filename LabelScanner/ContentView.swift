import SwiftUI
import VisionKit

struct ContentView: View {

    @State private var recognizedText: [RecognizedTextBlock] = []
    @State private var processedText: [RecognizedTextBlock] = []
    @State private var scannedProduct = ScannedProduct()
    @State private var aggregator = ScanAggregationService()
    @State private var isOCRFrozen = false
    @State private var frozenRawText: [RecognizedTextBlock] = []
    @State private var frozenProcessedText: [RecognizedTextBlock] = []
    
    // MARK: - UI State

    @State private var showExtractedData = true
    @State private var showOCRDebugging = false
    @State private var showProcessedText = true

    private let sorter = SpatialTextSorter()
    private let extractor = SpatialFieldExtractor()
    private let splitter = TextBlockSplitter()

    // MARK: - Computed Properties
    
    private var displayedOCRText: [RecognizedTextBlock] {

        if isOCRFrozen {

            return showProcessedText
                ? frozenProcessedText
                : frozenRawText

        }

        return showProcessedText
            ? processedText
            : sortedText

    }
    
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
                            ? "All Fields Detected"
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

                aggregator.reset()

                scannedProduct = ScannedProduct()

                isOCRFrozen = false

                frozenRawText.removeAll()

                frozenProcessedText.removeAll()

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
        .onAppear {
            testObservation()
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

                    Button {

                        toggleOCRFreeze()

                    } label: {

                        Label(
                            isOCRFrozen
                                ? "Resume Live OCR"
                                : "Freeze OCR",
                            systemImage: isOCRFrozen
                                ? "play.circle"
                                : "pause.circle"
                        )
                        .frame(maxWidth: .infinity)

                    }
                    .buttonStyle(.bordered)
                    .tint(isOCRFrozen ? .orange : .blue)

                    HStack {

                        Circle()
                            .fill(isOCRFrozen ? Color.orange : Color.green)
                            .frame(width: 8, height: 8)

                        Text(
                            isOCRFrozen
                                ? "OCR Snapshot Frozen"
                                : "Live OCR"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    }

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
    
    private func toggleOCRFreeze() {

        if isOCRFrozen {

            isOCRFrozen = false

            frozenRawText.removeAll()

            frozenProcessedText.removeAll()

        } else {

            let snapshot = recognizedText

            frozenRawText = sorter.sort(snapshot)

            frozenProcessedText = sorter.sort(
                splitter.split(snapshot)
            )

            isOCRFrozen = true

        }

    }

    private func processRecognizedText() {

        let splitBlocks = splitter.split(recognizedText)

        processedText = sorter.sort(splitBlocks)

        let incoming = extractor.extractProduct(
            from: processedText
        )
        
        print("""
        ======== AGGREGATION DEBUG ========

        INCOMING:
        MIN QTY: \(String(describing: incoming.minQty))
        CTN QTY: \(String(describing: incoming.ctnQty))

        CURRENT:
        MIN QTY: \(String(describing: scannedProduct.minQty))
        CTN QTY: \(String(describing: scannedProduct.ctnQty))

        ===================================
        """)

        // Reject a different recognised product.

        if let currentID = scannedProduct.itemNumber,
           let incomingID = incoming.itemNumber,
           currentID != incomingID {

            return

        }

        scannedProduct = aggregator.merge(
            incoming: incoming
        )

    }
    
    // MARK: - OCR Debugging View

    private var recognizedTextView: some View {

        LazyVStack(alignment: .leading, spacing: 10) {

            ForEach(displayedOCRText) { block in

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
                    
                    Text(
                        "Angle: " +
                        String(
                            format: "%.2f°",
                            Double(block.angleDegrees)
                        )
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    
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
    
    private func testObservation() {

        var observation = FieldObservation<Int>()

        observation.observe(12)
        observation.observe(6)
        observation.observe(6)
        observation.observe(6)

        print("Best value:", observation.bestValue as Any)

        print("Total:", observation.totalObservations)

        print("Agreement:", observation.agreement)

    }
    
}

#Preview {
    ContentView()
    
}
