import SwiftUI

struct BossWarningOverlay: View {
    let bossDisplayName: String
    @State private var pulse = false

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.red)
                .frame(height: 4)

            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 20, weight: .black))
                    Text("WARNING: BOSS APPROACHING")
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .tracking(1.2)
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 20, weight: .black))
                }
                .foregroundColor(Color(red: 1.0, green: 0.26, blue: 0.22))

                Text(bossDisplayName)
                    .font(.system(size: 13, weight: .heavy, design: .monospaced))
                    .foregroundColor(.white)
                    .tracking(1.4)
            }
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
            .background(Color.black.opacity(0.76))

            Rectangle()
                .fill(Color.red)
                .frame(height: 4)
        }
        .opacity(pulse ? 1.0 : 0.42)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.30).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .allowsHitTesting(false)
    }
}
