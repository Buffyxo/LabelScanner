
import Foundation
import VisionKit
import UIKit
import Combine

@MainActor
final class ScannerController: ObservableObject {

    weak var scanner: DataScannerViewController?

    func capturePhoto() async throws -> UIImage {

        guard let scanner else {

            throw ScannerError.scannerUnavailable
        }

        return try await scanner.capturePhoto()
    }
}

enum ScannerError: Error {

    case scannerUnavailable
}
