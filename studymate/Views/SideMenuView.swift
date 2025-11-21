import SwiftUI

// MARK: - Enum for Selected Screen
enum MenuSelection {
    case home
    case profile
    case settings
    case library
}

// MARK: - Side Menu
struct SideMenuView: View {
    @Binding var selectedMenu: MenuSelection
    @Binding var showMenu: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 25) {
            Button("Home") {
                withAnimation {
                    selectedMenu = .home
                    showMenu = false
                }
            }
            
            Button("Profile") {
                withAnimation {
                    selectedMenu = .profile
                    showMenu = false
                }
            }
            
            Button("Library") {
                withAnimation {
                    selectedMenu = .library
                    showMenu = false
                }
            }
            
            Button("Settings") {
                withAnimation {
                    selectedMenu = .settings
                    showMenu = false
                }
            }
            
            Spacer()
        }
        .padding()
        .frame(maxWidth: 250, alignment: .leading)
        .background(Color(.systemGray6))
    }
}
// MARK: - Preview
#Preview {
    HomeView()
}
