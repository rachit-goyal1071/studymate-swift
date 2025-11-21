import SwiftUI


struct HomeView: View {
    @State private var showMenu: Bool = false
    @State private var selectedMenu: MenuSelection = .home
    
    var body: some View {
        ZStack {
            NavigationView {
                VStack {
                    switch selectedMenu {
                    case .home:
                        ImportPDFView()
                    case .profile:
                        ProfileView()
                    case .library:
                        PDFLibraryView()
                    case .settings:
                        SettingsView()
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button {
                            withAnimation {
                                showMenu.toggle()
                            }
                        } label: {
                            Image(systemName: "line.horizontal.3")
                        }
                    }
                }
            }
            .navigationViewStyle(StackNavigationViewStyle())
            
            if showMenu {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation {
                            showMenu = false
                        }
                    }
                
                HStack(spacing: 0) {
                    SideMenuView(selectedMenu: $selectedMenu, showMenu: $showMenu)
                        .transition(.move(edge: .leading))
                    Spacer()
                }
            }
        }
    }
}
