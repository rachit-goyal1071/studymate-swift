import SwiftUI
import FirebaseFirestore
import FirebaseAuth

class LibraryViewController: ObservableObject {
    @Published var pdfs: [UploadedPDF] = []
    let db = Firestore.firestore()
    
    func fetchUserPDFs() async {
            guard let uid = Auth.auth().currentUser?.uid else { return }
            do {
                let snapshot = try await db.collection("users")
                    .document(uid)
                    .collection("documents")
                    .order(by: "createdAt", descending: true)
                    .getDocuments()
                
                self.pdfs = snapshot.documents.compactMap { doc in
                    try? doc.data(as: UploadedPDF.self)
                }
            } catch {
                print("Error fetching PDFs: \(error.localizedDescription)")
            }
        }
    
    func addDocument(_ document: StudyDocument) async {
            guard let uid = Auth.auth().currentUser?.uid else { return }
            do {
                _ = try db.collection("users").document(uid).collection("documents").addDocument(from: document)
            } catch {
                print("Error adding document: \(error)")
            }
        }
}
