import Vision
import UIKit

func performOCR(on image: UIImage) async -> String {
    return await withCheckedContinuation { continuation in
        guard let cgImage = image.cgImage else {
            continuation.resume(returning: "")
            return
        }

        let request = VNRecognizeTextRequest { request, error in
            guard error == nil else {
                continuation.resume(returning: "")
                return
            }

            let observations = request.results as? [VNRecognizedTextObservation] ?? []
            let text = observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
            continuation.resume(returning: text)
        }

        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = true
        request.recognitionLevel = .accurate

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try? handler.perform([request])
    }
}
