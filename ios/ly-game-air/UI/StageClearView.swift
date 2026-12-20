import SwiftUI

struct StageClearView: View {
    @ObservedObject var gameState: GameState
    let onPlayAgain: () -> Void
    let onChangeAircraft: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.68)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                VStack(spacing: 4) {
                    Text("STAGE CLEAR")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundColor(Color(red: 1.0, green: 0.86, blue: 0.24))
                        .tracking(2.0)

                    Text("\(gameState.stageTitle) • \(gameState.stageSubtitle)")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundColor(Color(red: 0.72, green: 0.86, blue: 1.0))
                        .tracking(1.2)
                }

                if gameState.isNewHighScore {
                    Text("NEW HI-SCORE!")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundColor(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color(red: 1.0, green: 0.84, blue: 0.22)))
                }

                VStack(spacing: 10) {
                    statRow(label: "ENEMIES DESTROYED", value: "\(gameState.kills)")
                    statRow(label: "REMAINING HP", value: "\(gameState.hpPercentage)%")
                    statRow(label: "HP CLEAR BONUS", value: "+\(formatNumber(gameState.hpBonus))", valueColor: Color(red: 0.35, green: 0.94, blue: 0.48))
                    Divider().background(Color.white.opacity(0.25))
                    statRow(label: "FINAL SCORE", value: formatNumber(gameState.score), valueColor: Color(red: 1.0, green: 0.88, blue: 0.30), large: true)
                    statRow(label: "HI-SCORE", value: formatNumber(gameState.highScore))
                }
                .padding(16)
                .background(Color.white.opacity(0.08))
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.white.opacity(0.18), lineWidth: 1)
                )

                VStack(spacing: 10) {
                    Button(action: onPlayAgain) {
                        Text("PLAY AGAIN")
                            .font(.system(size: 17, weight: .black, design: .rounded))
                            .tracking(1.2)
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                LinearGradient(
                                    colors: [Color(red: 1.0, green: 0.86, blue: 0.25), Color(red: 0.96, green: 0.64, blue: 0.12)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .cornerRadius(12)
                            .shadow(color: Color.orange.opacity(0.45), radius: 8, y: 3)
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
            .frame(maxWidth: 340)
            .background(
                LinearGradient(
                    colors: [Color(red: 0.11, green: 0.18, blue: 0.28), Color(red: 0.07, green: 0.11, blue: 0.18)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color(red: 1.0, green: 0.84, blue: 0.24).opacity(0.75), lineWidth: 2)
            )
            .shadow(color: .black.opacity(0.65), radius: 20, y: 8)
            .padding(.horizontal, 24)
        }
    }

    private func statRow(label: String, value: String, valueColor: Color = .white, large: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.system(size: large ? 13 : 11.5, weight: .bold, design: .rounded))
                .foregroundColor(Color(red: 0.72, green: 0.82, blue: 0.92))
            Spacer()
            Text(value)
                .font(.system(size: large ? 20 : 15, weight: .black, design: .monospaced))
                .foregroundColor(valueColor)
        }
    }

    private func formatNumber(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}
