import SwiftUI
import VisionKit

struct ContentView: View {

    @State private var recognizedText: [String] = []

    var body: some View {

        VStack(spacing: 16) {

            Text("Label Scanner")
                .font(.largeTitle)
                .bold()

            if DataScannerViewController.isSupported &&
                DataScannerViewController.isAvailable {

                LiveScannerView(
                    recognizedText: $recognizedText
                )
                .frame(height: 400)
                .clipShape(
                    RoundedRectangle(cornerRadius: 16)
                )

            } else {

                Text("Live scanner is unavailable.")
                    .foregroundStyle(.red)
            }

            Text("Recognised Text")
                .font(.headline)

            ScrollView {

                VStack(alignment: .leading, spacing: 8) {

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
                }
            }
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
