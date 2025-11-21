import SwiftUI

struct LoginRegisterView : View {
    
    @ObservedObject var vm = LoginRegisterViewModel()
    
    var body: some View {
        VStack{
            vm.isLoginViewShown ?
            HeaderView(
                title: "Study Mate",
                subtitle: "Your Best AI Teacher",
                angle: 15,
                color: Color.blue
            ):HeaderView(
                title: "Study Mate",
                subtitle: "Your Best AI Teacher",
                angle: -15,
                color: Color.green
            )
            
            Form {
                
                if !vm.errorMessage.isEmpty {
                    Text(vm.errorMessage)
                        .foregroundColor(.red)
                }
                
                if !vm.isLoginViewShown {
                    TextField("Full Name", text: $vm.name)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                TextField("Email Address", text: $vm.email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .autocapitalization(.none)
                SecureField("Password", text: $vm.password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                TLButton(
                    title: "Log In",
                    background: .blue,
                    
                    action: {
                        vm.isLoginViewShown ? vm.login() : vm.register()
                    },
                    textColor: .white
                )
                
            }
            
            // create account
            VStack{
                Text("New Around Here")
                TLButton(
                    title: "Create an Account",
                    background: .clear,
                    action: {
                        vm.isLoginViewShown.toggle()
                    },
                    textColor: .black
                )
            }
            .padding(.bottom,50)
        }
    }
}
