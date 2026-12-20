import SwiftUI

struct BombButtonView: View {
    let bombCount: Int
    let isEnabled: Bool
    let onTrigger: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            guard bombCount > 0, isEnabled else { return }
            withAnimation(.spring(response: 0.18, dampingFraction: 0.55)) {
                isPressed = true
            }
            onTrigger()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(.easeOut(duration: 0.15)) {
                    isPressed = false
                }
            }
        }) {
            ZStack(alignment: .bottomTrailing) {
                Image("btn_bomb")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 72, height: 72)
                    .shadow(color: .black.opacity(0.55), radius: 5, y: 3)
                    .opacity(bombCount > 0 ? 1.0 : 0.38)
                    .saturation(bombCount > 0 ? 1.0 : 0.25)

                Text("x\(bombCount)")
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: .black, radius: 1, x: 1.5, y: 1.5)
                    .shadow(color: .black, radius: 2, x: -1, y: -1)
                    .offset(x: 8, y: 4)
            }
            .scaleEffect(isPressed ? 0.88 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(bombCount <= 0 || !isEnabled)
        .accessibilityLabel("Activate Bomb, \(bombCount) remaining")
    }
}
