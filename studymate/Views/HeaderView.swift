import SwiftUI

struct HeaderView: View {
    let title: String
    let subtitle: String
    let angle: Double
    let color: Color
    
    var body: some View{
        ZStack{
                RoundedRectangle(cornerRadius: 10)
                .foregroundColor(color)
                    .rotationEffect(Angle(degrees: angle))
                    .offset(y: -30)
                VStack{
                    Text(title)
                        .font(.system(size: 50))
                        .foregroundStyle(Color.white)
                        .bold()
                    Text(subtitle)
                        .font(.system(size: 30))
                        .foregroundStyle(Color.white)
                        
                }
            }
            .frame(
                width: UIScreen.main.bounds.width * 3,
                height: 300)
            .offset(y: -120)
    }
}
