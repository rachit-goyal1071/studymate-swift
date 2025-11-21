
import SwiftUI

struct TLButton: View {
    let title: String
    let background: Color
    let action: () -> Void
    let textColor: Color
    let height: Double = 60
    let width: Double = 240
    
    var body: some View {
        Button {
            action ()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .foregroundColor(background)
                
                Text(title)
                    .foregroundColor(textColor)
                    .bold()
            }
            .padding()
        }
        .frame(width: width, height: height)
    }
}
