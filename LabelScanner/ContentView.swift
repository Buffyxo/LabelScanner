import SwiftUI

struct ContentView: View {

    @State private var recognizedText: [String] = []
    @State private var errorMessage = ""

    private let ocrService = OCRService()

    var body: some View {

        ScrollView {

            VStack(spacing: 20) {

                Text("Label Scanner")
                    .font(.largeTitle)
                    .bold()

                Image("sample_label")
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 350)

                Button("Recognize Text") {
                    recognizeLabel()
                }
                .buttonStyle(.borderedProminent)

                Text("Recognition Results")
                    .font(.headline)

                ForEach(
                    recognizedText.indices,
                    id: \.self
                ) { index in

                    Text(recognizedText[index])
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                }

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }
            .padding()
        }
    }

    private func recognizeLabel() {

        guard let image = UIImage(named: "sample_label") else {
            errorMessage = "Sample image not found."
            return
        }

        do {
            recognizedText = try ocrService.recognizeText(in: image)
            errorMessage = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    ContentView()
}
