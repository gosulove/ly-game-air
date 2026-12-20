import SwiftUI

/// Minimalist bottom-right single-button control for the ULTRA CANNON energy ultimate.
/// Symmetrical with BombButtonView (72x72):
/// - 0%–99% Charging: dark metallic bezel (`btn_ultra_charging`) + circular golden progress ring + percentage.
/// - 100% Ready: pulsing golden `btn_ultra_ready` ("ULTRA CANNON") with glow halo.
/// - Active Firing (3s): electrified pulsing `btn_ultra_firing` with draining ring.
struct UltraCannonButtonView: View {
    let chargeFraction: Double
    let chargePercentage: Int
    let isReady: Bool
    let isFiring: Bool
    let remainingFraction: Double
    let isEnabled: Bool
    let onTrigger: () -> Void

    @State private var pulseReady = false
    @State private var pulseFiring = false
    @State private var isPressed = false

    private let buttonSize: CGFloat = 72

    var body: some View {
        Button(action: {
            guard isReady, isEnabled else { return }
            withAnimation(.spring(response: 0.16, dampingFraction: 0.55)) {
                isPressed = true
            }
            onTrigger()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(.easeOut(duration: 0.14)) {
                    isPressed = false
                }
            }
        }) {
            ZStack {
                if isFiring {
                    // Active Firing state (3.0s)
                    Circle()
                        .fill(Color(red: 1.0, green: 0.85, blue: 0.25).opacity(pulseFiring ? 0.42 : 0.18))
                        .frame(width: buttonSize + 14, height: buttonSize + 14)
                        .blur(radius: 5)

                    Image("btn_ultra_firing")
                        .resizable()
                        .scaledToFit()
                        .frame(width: buttonSize + 8, height: buttonSize + 8)
                        .shadow(color: Color(red: 1.0, green: 0.82, blue: 0.20).opacity(0.85), radius: 8)

                    // Smooth draining duration arc
                    Circle()
                        .trim(from: 0, to: CGFloat(max(0.0, min(1.0, remainingFraction))))
                        .stroke(
                            Color.white.opacity(0.92),
                            style: StrokeStyle(lineWidth: 3.0, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: buttonSize - 6, height: buttonSize - 6)
                } else if isReady {
                    // 100% Ready state — pulsing golden ULTRA CANNON emblem
                    Circle()
                        .fill(Color(red: 1.0, green: 0.78, blue: 0.16).opacity(pulseReady ? 0.36 : 0.12))
                        .frame(width: buttonSize + 12, height: buttonSize + 12)
                        .blur(radius: 5)

                    Image("btn_ultra_ready")
                        .resizable()
                        .scaledToFit()
                        .frame(width: buttonSize, height: buttonSize)
                        .shadow(color: Color(red: 1.0, green: 0.76, blue: 0.16).opacity(0.75), radius: 7, y: 2)
                        .scaleEffect(pulseReady ? 1.06 : 0.99)
                } else {
                    // 0%–99% Charging state — dark metallic armored bezel + circular progress ring
                    Image("btn_ultra_charging")
                        .resizable()
                        .scaledToFit()
                        .frame(width: buttonSize, height: buttonSize)
                        .shadow(color: .black.opacity(0.55), radius: 5, y: 3)

                    // Track ring
                    Circle()
                        .stroke(Color.white.opacity(0.14), lineWidth: 4.5)
                        .frame(width: buttonSize - 14, height: buttonSize - 14)

                    // Progress ring gradually filling toward 100%
                    Circle()
                        .trim(from: 0, to: CGFloat(max(0.0, min(1.0, chargeFraction))))
                        .stroke(
                            AngularGradient(
                                gradient: Gradient(colors: [
                                    Color(red: 1.0, green: 0.62, blue: 0.12),
                                    Color(red: 1.0, green: 0.88, blue: 0.30),
                                    Color(red: 1.0, green: 0.98, blue: 0.72)
                                ]),
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: buttonSize - 14, height: buttonSize - 14)
                        .animation(.easeOut(duration: 0.22), value: chargeFraction)

                    VStack(spacing: -1) {
                        Text("\(chargePercentage)%")
                            .font(.system(size: 14, weight: .black, design: .rounded))
                            .foregroundColor(Color.white.opacity(0.92))
                            .shadow(color: .black, radius: 1.5, y: 1)
                        Text("ULTRA")
                            .font(.system(size: 7.5, weight: .heavy, design: .monospaced))
                            .foregroundColor(Color(red: 0.78, green: 0.88, blue: 1.0).opacity(0.75))
                            .tracking(0.6)
                    }
                }
            }
            .frame(width: buttonSize + 8, height: buttonSize + 8)
            .scaleEffect(isPressed ? 0.88 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(!isReady || !isEnabled)
        .accessibilityLabel(isReady ? "Fire Ultra Cannon" : "Ultra Cannon charging \(chargePercentage) percent")
        .onAppear {
            withAnimation(.easeInOut(duration: 0.68).repeatForever(autoreverses: true)) {
                pulseReady = true
            }
            withAnimation(.easeInOut(duration: 0.16).repeatForever(autoreverses: true)) {
                pulseFiring = true
            }
        }
    }
}
