import SwiftUI
import FirebaseAuth
import FirebaseFirestore

class ProfileViewModel: ObservableObject {
    @Published var name: String = ""
    @Published var email: String = ""
    
    func getCredentials() async {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        
        let db = Firestore.firestore()
        let docRef = db.collection("users").document(userId)
        
        do {
            let document = try await docRef.getDocument()
            
            if let data = document.data() {
                if let name = data["name"] as? String {
                    self.name = name
                }
                if let email = data["email"] as? String {
                    self.email = email
                }
            } else {
                print("No document found.")
            }
        } catch {
            print("Error fetching document: \(error)")
        }
    }
    
    func logout() {
        do {
            try Auth.auth().signOut()
        } catch {
            print("Error signing out: \(error)")
        }
    }
}
