import SwiftUI

struct ContentView: View {
    @StateObject var vm = MainViewModel()
    
    var body: some View {
        if vm.isLoggedIn, !vm.currentUserId.isEmpty {
            accountView
        } else {
            LoginRegisterView()
        }
    }
    
    @ViewBuilder
    var accountView: some View {
//        VStack {
//            Image(systemName: "globe")
//                .imageScale(.large)
//                .foregroundStyle(.tint)
//            Text("Hello, world!")
//        }
//        .padding()
        HomeView()
    }
}

