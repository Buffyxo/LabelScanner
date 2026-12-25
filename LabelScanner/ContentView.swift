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
    @StateObject private var scannerController = ScannerController()
    @State private var isCapturingPhoto = false
    @State private var capturedPhoto: UIImage?
    @State private var staticOCRResults: [String] = []
    @State private var captureStatus = "Ready to capture"
    @State private var preprocessingMode:
        ImagePreprocessingMode = .original
    @State private var preprocessedPhoto: UIImage?
    
    private var cropSelectionView: some View {

        Group {

            if let image = capturedPhoto {

                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .overlay {

                        GeometryReader { geometry in

                            let width = geometry.size.width
                            let height = geometry.size.height

                            Rectangle()
                                .fill(Color.green.opacity(0.15))
                                .overlay {

                                    Rectangle()
                                        .stroke(
                                            Color.green,
                                            lineWidth: 2
                                        )
                                }
                                .frame(
                                    width: cropRect.width * width,
                                    height: cropRect.height * height
                                )
                                .position(
                                    x: cropRect.midX * width,
                                    y: cropRect.midY * height
                                )
                        }
                    }
                    .frame(maxHeight: 350)
            }
        }
    }

    
    // MARK: - Region Cropping State

    @State private var cropX: Double = 0.45
    @State private var cropY: Double = 0.55
    @State private var cropWidth: Double = 0.25
    @State private var cropHeight: Double = 0.10

    @State private var croppedPhoto: UIImage?
    @State private var croppedOCRResults: [String] = []

    @State private var isRecognizingRegion = false
    @State private var regionStatus = "Select a region"
    
    // MARK: - UI State

    @State private var showExtractedData = true
    @State private var showOCRDebugging = false
    @State private var showProcessedText = true

    private let sorter = SpatialTextSorter()
    private let extractor = SpatialFieldExtractor()
    private let splitter = TextBlockSplitter()
    private let ocrService = OCRService()
    private let imagePreprocessor =
        ImagePreprocessingService()

    // MARK: - Computed Properties
    
    
    private var regionOCRDebuggingSection: some View {

        GroupBox("Region OCR Debugging") {

            VStack(alignment: .leading, spacing: 16) {

                if capturedPhoto != nil {

                    cropSelectionView

                    Text("Horizontal Position")

                    Slider(
                        value: $cropX,
                        in: 0...0.95
                    )

                    Text("Vertical Position")

                    Slider(
                        value: $cropY,
                        in: 0...0.95
                    )

                    Text("Crop Width")

                    Slider(
                        value: $cropWidth,
                        in: 0.02...1.0
                    )

                    Text("Crop Height")

                    Slider(
                        value: $cropHeight,
                        in: 0.02...1.0
                    )
                    
                    Divider()

                    Text("Image Preprocessing")
                        .font(.headline)

                    Picker(
                        "Preprocessing Mode",
                        selection: $preprocessingMode
                    ) {

                        ForEach(ImagePreprocessingMode.allCases) { mode in

                            Text(mode.rawValue)
                                .tag(mode)
                        }
                    }
                    .pickerStyle(.menu)
                    .disabled(isRecognizingRegion)

                    Button {

                        Task {

                            await recognizeSelectedRegion()
                        }

                    } label: {

                        Label(
                            isRecognizingRegion
                                ? "Recognizing..."
                                : "Recognize Selected Region",
                            systemImage: "viewfinder"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(isRecognizingRegion)

                    Text(regionStatus)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let croppedPhoto {

                        Divider()

                        Text("Cropped Image")
                            .font(.headline)

                        Image(uiImage: croppedPhoto)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 180)
                    }

                    Divider()
                    
                    
                    if let preprocessedPhoto {

                        Divider()

                        Text("Preprocessed Image")
                            .font(.headline)

                        Image(uiImage: preprocessedPhoto)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 180)

                        if let cgImage = preprocessedPhoto.cgImage {

                            Text(
                                "Resolution: \(cgImage.width) × \(cgImage.height)"
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }


                    Text("Region OCR Results")
                        .font(.headline)

                    if croppedOCRResults.isEmpty {

                        Text("No results available")
                            .foregroundStyle(.secondary)

                    } else {

                        ForEach(
                            croppedOCRResults.indices,
                            id: \.self
                        ) { index in

                            Text(croppedOCRResults[index])
                                .textSelection(.enabled)
                        }
                    }

                } else {

                    Text("Capture a photo first.")
                        .foregroundStyle(.secondary)
                }
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
        }
    }

    
    private var cropRect: CGRect {

        CGRect(
            x: cropX,
            y: cropY,
            width: min(cropWidth, 1.0 - cropX),
            height: min(cropHeight, 1.0 - cropY)
        )
    }
    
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
            
            Button {

                Task {

                    await captureAndRecognize()
                }

            } label: {

                Label(
                    isCapturingPhoto
                        ? "Recognizing..."
                        : "Capture & Recognize",

                    systemImage: "camera"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(isCapturingPhoto)
            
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
                    
                    regionOCRDebuggingSection

                    staticOCRDebuggingSection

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
                    recognizedText: $recognizedText,
                    scannerController: scannerController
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
    
    // MARK: - Static OCR Debugging
    
    private var staticOCRDebuggingSection: some View {

        GroupBox("Static OCR Debugging") {

            VStack(alignment: .leading, spacing: 12) {

                Text(captureStatus)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if isCapturingPhoto {

                    ProgressView()
                }

                if let image = capturedPhoto {

                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 250)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 12)
                        )
                }

                Divider()

                Text("Recognized Text")
                    .font(.headline)

                if staticOCRResults.isEmpty {

                    Text("No results available")
                        .foregroundStyle(.secondary)

                } else {

                    ForEach(
                        staticOCRResults.indices,
                        id: \.self
                    ) { index in

                        Text(staticOCRResults[index])
                            .font(.subheadline)
                            .textSelection(.enabled)
                    }
                }
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
        }
    }

    
    // MARK: - OCR Processing
    
    @MainActor
    private func recognizeSelectedRegion() async {
        
        preprocessedPhoto = nil

        guard let image = capturedPhoto,
              !isRecognizingRegion else {

            return
        }

        isRecognizingRegion = true

        croppedPhoto = nil
        croppedOCRResults = []

        regionStatus = "Cropping image..."

        defer {

            isRecognizingRegion = false
        }

        guard let cropped = imagePreprocessor.crop(
            image,
            to: cropRect
        ) else {

            regionStatus = "Image cropping failed"

            return
        }

        croppedPhoto = cropped

        regionStatus = "Preprocessing image..."

        let selectedMode = preprocessingMode

        let processedImage = imagePreprocessor.preprocess(
            cropped,
            mode: selectedMode
        )

        preprocessedPhoto = processedImage

        regionStatus = "Recognizing region..."

        print("Preprocessing mode: \(selectedMode.rawValue)")

        do {

            
            let blocks = try await Task.detached(
                priority: .userInitiated
            ) {

                try OCRService().recognizeTextBlocks(
                    in: processedImage
                )

            }.value

            let splitBlocks = splitter.split(blocks)

            let sortedBlocks = sorter.sort(splitBlocks)

            let results = sortedBlocks.map { $0.text }

            croppedOCRResults = results

            for block in sortedBlocks {

                print("""
                ======== REGION GEOMETRY ========

                Text: \(block.text)

                X: \(block.bounds.minX)
                Y: \(block.bounds.minY)

                Width: \(block.width)
                Height: \(block.height)

                Angle: \(block.angleDegrees)

                ================================
                """)
            }
            
            
            let observation = extractor.extractProduct(
                from: sortedBlocks
            )

            let product = observation.product

            print("""
            ======== REGION FIELD EXTRACTION ========

            MIN QTY:
            \(String(describing: product.minQty))

            CTN QTY:
            \(String(describing: product.ctnQty))

            PRICE:
            \(String(describing: product.price))

            MIN QTY Confidence:
            \(String(describing: observation.confidence(for: .minQty)))

            CTN QTY Confidence:
            \(String(describing: observation.confidence(for: .ctnQty)))

            PRICE Confidence:
            \(String(describing: observation.confidence(for: .price)))

            =========================================
            """)



            regionStatus = results.isEmpty
                ? "No text recognized"
                : "Recognized \(results.count) text blocks"

            print("""
            ======== REGION OCR RESULTS ========

            \(results.joined(separator: "\n"))

            ====================================
            """)

        } catch {

            regionStatus = "Failed: \(error.localizedDescription)"
        }
    }

    
    @MainActor
    private func captureAndRecognize() async {

        guard !isCapturingPhoto else {
            return
        }
        
        croppedPhoto = nil
        croppedOCRResults = []
        regionStatus = "Select a region"

        isCapturingPhoto = true

        capturedPhoto = nil
        staticOCRResults = []

        captureStatus = "Capturing photo..."

        print("[CAPTURE] Capture requested")

        defer {
            isCapturingPhoto = false
        }

        do {

            let image = try await scannerController.capturePhoto()

            capturedPhoto = image

            captureStatus = "Photo captured. Recognizing text..."

            print("[CAPTURE] Photo captured successfully")
            print("[CAPTURE] Image size: \(image.size)")

            let results = try await Task.detached(
                priority: .userInitiated
            ) {

                try OCRService().recognizeText(in: image)

            }.value

            staticOCRResults = results

            captureStatus = results.isEmpty
                ? "No text recognized"
                : "Recognized \(results.count) text blocks"

            print("""
            ======== STATIC OCR RESULTS ========

            \(results.joined(separator: "\n"))

            ====================================
            """)

        } catch {

            captureStatus = "Failed: \(error.localizedDescription)"

            print("[CAPTURE] Error: \(error)")
        }
    }


    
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

        let observation = extractor.extractProduct(
            from: processedText
        )

        let incoming = observation.product

        print("""
        ======== AGGREGATION DEBUG ========

        INCOMING:

        MIN QTY: \(String(describing: incoming.minQty))
        Confidence: \(String(describing: observation.confidence(for: .minQty)))

        CTN QTY: \(String(describing: incoming.ctnQty))
        Confidence: \(String(describing: observation.confidence(for: .ctnQty)))

        PRICE: \(String(describing: incoming.price))
        Confidence: \(String(describing: observation.confidence(for: .price)))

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
            incoming: observation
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

        observation.observe(12, confidence: 0.55)
        observation.observe(12, confidence: 0.60)
        observation.observe(12, confidence: 0.65)

        observation.observe(6, confidence: 0.95)
        observation.observe(6, confidence: 0.98)

        print("""
        ======== WEIGHTED OBSERVATION TEST ========

        Observations: \(observation.observations)

        Weighted scores: \(observation.weightedObservations)

        Best value: \(String(describing: observation.bestValue))

        Weighted agreement: \(observation.weightedAgreement)

        Average confidence: \(observation.averageConfidence)

        ===========================================
        """)

        assert(
            observation.bestValue == 6,
            "Weighted observation test failed"
        )
    }

    
}

#Preview {
    ContentView()
    
}
