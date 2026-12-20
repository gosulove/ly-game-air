import SwiftUI

struct GameOverView: View {
    @ObservedObject var gameState: GameState
    let onRetry: () -> Void
    let onChangeAircraft: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.72)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                VStack(spacing: 4) {
                    Text("GAME OVER")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundColor(Color(red: 1.0, green: 0.28, blue: 0.24))
                        .tracking(2.0)

                    Text("\(gameState.stageTitle) • \(gameState.stageSubtitle)")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundColor(Color(red: 0.76, green: 0.84, blue: 0.94))
                }

                VStack(spacing: 10) {
                    row("SCORE", formatNumber(gameState.score), color: Color(red: 1.0, green: 0.88, blue: 0.30))
                    row("HI-SCORE", formatNumber(gameState.highScore))
                    row("ENEMIES DESTROYED", "\(gameState.kills)")
                }
                .padding(16)
                .background(Color.white.opacity(0.08))
                .cornerRadius(12)

                VStack(spacing: 10) {
                    Button(action: onRetry) {
                        Text("RETRY STAGE 1")
                            .font(.system(size: 17, weight: .black, design: .rounded))
                            .tracking(1.2)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                LinearGradient(
                                    colors: [Color(red: 0.92, green: 0.22, blue: 0.18), Color(red: 0.72, green: 0.10, blue: 0.12)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .cornerRadius(12)
                    }

                    Button(action: onChangeAircraft) {
                        Text("CHANGE AIRCRAFT")
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .tracking(1.0)
                            .foregroundColor(Color(red: 0.78, green: 0.90, blue: 1.0))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(Color.white.opacity(0.10))
                            .cornerRadius(11)
                            .overlay(
                                RoundedRectangle(cornerRadius: 11)
                                    .stroke(Color.white.opacity(0.22), lineWidth: 1)
                            )
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 320)
            .background(Color(red: 0.10, green: 0.14, blue: 0.22))
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.red.opacity(0.70), lineWidth: 2)
            )
            .shadow(color: .black.opacity(0.65), radius: 20, y: 8)
            .padding(.horizontal, 24)
        }
    }

    private func row(_ title: String, _ value: String, color: Color = .white) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(Color(red: 0.72, green: 0.82, blue: 0.92))
            Spacer()
            Text(value)
                .font(.system(size: 16, weight: .black, design: .monospaced))
                .foregroundColor(color)
        }
    }

    private func formatNumber(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}
