import PDFKit
import UniformTypeIdentifiers
import SwiftUI
import FirebaseFirestore
import FirebaseAuth
import AWSS3
import AWSCore

struct DocumentPicker: UIViewControllerRepresentable {
    var onPick: (URL) -> Void
    let db = Firestore.firestore()
    var onUploadComplete: (() -> Void)? = nil
    
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf])
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    func uploadPdfToFirebase(_ pdfUrl: URL) {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        
        let fileName = "\(Date().timeIntervalSince1970).pdf"
        let key = "materials/\(userId)/\(fileName)"
        let expression = AWSS3TransferUtilityUploadExpression()
        let transferUtility = AWSS3TransferUtility.default()
        
        transferUtility.uploadFile(
            pdfUrl,
            bucket: "studymate-aws-bucket",
            key: key,
            contentType: "application/pdf",
            expression: expression
        ) {
            task , error in
            if let error = error {
                print("error uploading: \(error.localizedDescription)")
                return
            }
            
            let request = AWSS3GetPreSignedURLRequest()
            request.bucket = "studymate-aws-bucket"
            request.key = key
            request.httpMethod = .GET
            request.expires = Date(timeIntervalSinceNow: 3600 * 24 * 7)
            
            let preSignedURLBuilder = AWSS3PreSignedURLBuilder.default()
            preSignedURLBuilder.getPreSignedURL(request).continueWith { task in
                if let error = task.error {
                    print("error creating url \(error.localizedDescription)")
                    return
                } else if let url = task.result {
                    let downloadURL = url.absoluteString
                    
                    let pdfData: [String: Any] = [
                        "fileUrl": downloadURL!,
                        "fileName": fileName,
                        "createdAt": Timestamp(date: Date())
                    ]
                    db.collection("users")
                        .document(userId)
                        .collection("documents")
                        .document("\(Date().timeIntervalSince1970)")
                        .setData(pdfData) { error in
                            if let error = error {
                                print("error saving url \(error.localizedDescription)")
                                return
                            }
                            
                            DispatchQueue.main.async {
                                onUploadComplete?()
                            }
                        }
                }
                return nil
            }
        }
    }
    
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: DocumentPicker
        init(_ parent: DocumentPicker) {self.parent = parent}
        
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else {return}
            parent.onPick(url)
            parent.uploadPdfToFirebase(url)
        }
    }
}

extension String {
    func cleanedText() -> String {
        self
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
