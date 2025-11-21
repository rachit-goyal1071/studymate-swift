import SwiftUI
import FirebaseFirestore
import FirebaseAuth

class LoginRegisterViewModel: ObservableObject {
    @Published var isLoginViewShown: Bool = true
    @Published var name: String = ""
    @Published var email: String = ""
    @Published var password: String = ""
    @Published var errorMessage: String = ""
    
    init () {}
    
    func register() {
        guard validate(containsName: true) else {
            return
        }
        Auth.auth().createUser(withEmail: email, password: password) { result, error in
            if let error = error {
                self.errorMessage = error.localizedDescription
                return
            }
            guard let user = result?.user else {
                self.errorMessage = "Failed to create user."
                return
            }
            self.insertNewRecord(id: user.uid)
        }
    }
    
    func login() {
        guard validate(containsName: false) else {
            return
        }
        Auth.auth().signIn(withEmail: email, password: password)
    }
    
    private func insertNewRecord(id: String) {
        let newUser = User(
            id: id,
            email: email,
            name: name,
            joined: Date().timeIntervalSince1970
        )
        
        let db = Firestore.firestore()
        
        db.collection("users")
            .document(id)
            .setData(newUser.asDictionary())
    }
    
    private func validate(containsName: Bool) -> Bool{
        guard (
            (containsName ? !name.trimmingCharacters(in: .whitespaces).isEmpty : true)),
              !email.trimmingCharacters(in: .whitespaces).isEmpty,
              !password.trimmingCharacters(in: .whitespaces).isEmpty
        else {
            errorMessage = "Please fill in all fields."
            return false
        }
        
        guard email.contains("@") && email.contains(".") else {
            errorMessage = "Please enter a valid email address."
            return false
        }
        
        guard password.trimmingCharacters(in: .whitespaces).count >= 6 else {
            return false
        }
        
        return true
              
    }
}
