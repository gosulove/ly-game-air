import SwiftUI

struct PauseOverlayView: View {
    @ObservedObject var gameState: GameState
    let onResume: () -> Void
    let onRestart: () -> Void
    let onToggleMute: () -> Void
    let onChangeAircraft: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.65)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                Text("PAUSED")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .tracking(2.0)

                Text("\(gameState.stageTitle) • \(gameState.stageSubtitle)")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(Color(red: 0.72, green: 0.84, blue: 0.96))

                VStack(spacing: 10) {
                    Button(action: onResume) {
                        Text("RESUME")
                            .font(.system(size: 16, weight: .black, design: .rounded))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color(red: 0.30, green: 0.90, blue: 0.44))
                            .cornerRadius(10)
                    }

                    Button(action: onToggleMute) {
                        HStack(spacing: 8) {
                            Image(systemName: gameState.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            Text(gameState.isMuted ? "SOUND: OFF" : "SOUND: ON")
                        }
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Color.white.opacity(0.14))
                        .cornerRadius(10)
                    }

                    Button(action: onChangeAircraft) {
                        Text("CHANGE AIRCRAFT")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(Color(red: 0.78, green: 0.90, blue: 1.0))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(Color.white.opacity(0.10))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.white.opacity(0.24), lineWidth: 1)
                            )
                    }

                    Button(action: onRestart) {
                        Text("RESTART STAGE")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(Color(red: 1.0, green: 0.45, blue: 0.40))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(Color.red.opacity(0.16))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.red.opacity(0.45), lineWidth: 1)
                            )
                    }
                }
                .padding(.top, 6)
            }
            .padding(24)
            .frame(maxWidth: 290)
            .background(Color(red: 0.10, green: 0.16, blue: 0.24))
            .cornerRadius(18)
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.white.opacity(0.25), lineWidth: 1.5)
            )
        }
    }
}
