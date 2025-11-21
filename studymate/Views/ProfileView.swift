import SwiftUI

struct ProfileView: View {
    @ObservedObject var vm = ProfileViewModel()
    var body: some View {
        VStack{
            TLButton(
                title: "Logout",
                background:.red,
                action: {
                    vm.logout()
                },
                textColor: .white
            )
        }
    }
}
