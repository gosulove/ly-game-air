import SwiftUI

struct HUDView: View {
    @ObservedObject var gameState: GameState
    let onPauseTapped: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            // Main Arcade Top Bar matching reference mockup
            ZStack(alignment: .top) {
                // Dark steel horizontal bar background
                VStack(spacing: 0) {
                    LinearGradient(
                        colors: [
                            Color(red: 0.14, green: 0.20, blue: 0.28),
                            Color(red: 0.10, green: 0.15, blue: 0.22)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 52)
                    Rectangle()
                        .fill(Color(red: 0.56, green: 0.67, blue: 0.78))
                        .frame(height: 2)
                }

                // Angled center Stage Badge
                StageBadgeShape()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.20, green: 0.27, blue: 0.36),
                                Color(red: 0.12, green: 0.18, blue: 0.25)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        StageBadgeShape()
                            .stroke(Color(red: 0.64, green: 0.74, blue: 0.84), lineWidth: 2)
                    )
                    .frame(width: 132, height: 60)
                    .shadow(color: .black.opacity(0.45), radius: 4, y: 2)

                // Top Bar Content Row
                HStack(alignment: .center, spacing: 4) {
                    // Left: 1P SCORE & HI-SCORE
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 4) {
                            Text("1P SCORE")
                                .font(.system(size: 10, weight: .heavy, design: .rounded))
                                .foregroundColor(Color(red: 0.68, green: 0.80, blue: 0.92))
                            Text(formattedScore(gameState.score))
                                .font(.system(size: 15, weight: .black, design: .monospaced))
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        HStack(spacing: 4) {
                            Text("HI-SCORE")
                                .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 0.55, green: 0.66, blue: 0.78))
                            Text(formattedScore(gameState.highScore))
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundColor(Color(red: 0.85, green: 0.92, blue: 1.0))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // Center: STAGE 1 / SEA FRONT
                    VStack(spacing: 0) {
                        Text(gameState.stageTitle)
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .tracking(0.6)
                        Text(gameState.stageSubtitle)
                            .font(.system(size: 9.5, weight: .bold, design: .rounded))
                            .foregroundColor(Color(red: 0.74, green: 0.84, blue: 0.94))
                            .tracking(1.0)
                    }
                    .frame(width: 112)
                    .padding(.top, 4)

                    // Right: HP Icon + Segmented Green Bar + 100%
                    HStack(spacing: 4) {
                        Image("icon_health")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 17, height: 17)

                        SegmentedHPBar(percentage: gameState.hpPercentage)
                            .frame(width: 66, height: 13)

                        Text("\(gameState.hpPercentage)%")
                            .font(.system(size: 11.5, weight: .black, design: .monospaced))
                            .foregroundColor(.white)
                            .frame(width: 36, alignment: .trailing)
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(.horizontal, 10)
                .frame(height: 52)
            }

            // Secondary row: Weapon level pill with HD golden winged P emblem & subtle Pause button
            HStack {
                HStack(spacing: 5) {
                    Image("icon_power")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                    Text("LV.\(gameState.weaponLevel)")
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundColor(.black)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(Color(red: 1.0, green: 0.82, blue: 0.22))
                        )
                    Text(gameState.weaponName)
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundColor(.white.opacity(0.92))
                        .tracking(0.4)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.black.opacity(0.42))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))

                Spacer()

                Button(action: onPauseTapped) {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 12, weight: .black))
                        .foregroundColor(.white)
                        .frame(width: 30, height: 30)
                        .background(Color.black.opacity(0.45))
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.28), lineWidth: 1))
                }
                .accessibilityLabel("Pause Game")
            }
            .padding(.horizontal, 12)

            // Dedicated Boss HP Bar during Boss Battle
            if gameState.bossActive {
                BossHPBarView(
                    name: "\(gameState.bossName) (\(gameState.bossCodeName))",
                    fraction: gameState.bossHPFraction,
                    isPhase2: gameState.bossIsPhase2
                )
                .padding(.horizontal, 16)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: gameState.bossActive)
    }

    private func formattedScore(_ value: Int) -> String {
        let clamped = max(0, value)
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = ","
        let raw = formatter.string(from: NSNumber(value: clamped)) ?? "\(clamped)"
        if clamped < 100_000 {
            let padded = String(format: "%06d", clamped)
            let idx = padded.index(padded.startIndex, offsetBy: 3)
            return "\(padded[..<idx]),\(padded[idx...])"
        }
        return raw
    }
}

private struct StageBadgeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let bevel: CGFloat = 18
        path.move(to: CGPoint(x: 0, y: 0))
        path.addLine(to: CGPoint(x: rect.width, y: 0))
        path.addLine(to: CGPoint(x: rect.width - bevel, y: rect.height))
        path.addLine(to: CGPoint(x: bevel, y: rect.height))
        path.closeSubpath()
        return path
    }
}

private struct SegmentedHPBar: View {
    let percentage: Int
    private let segmentCount = 10

    var body: some View {
        let filledSegments = Int(ceil(Double(percentage) / 100.0 * Double(segmentCount)))
        let activeColor: Color = {
            if percentage > 50 {
                return Color(red: 0.24, green: 0.88, blue: 0.36)
            } else if percentage > 25 {
                return Color(red: 0.98, green: 0.78, blue: 0.18)
            } else {
                return Color(red: 0.95, green: 0.24, blue: 0.20)
            }
        }()

        HStack(spacing: 1.5) {
            ForEach(0..<segmentCount, id: \.self) { idx in
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(idx < filledSegments ? activeColor : Color(white: 0.16))
            }
        }
        .padding(2)
        .background(Color(red: 0.06, green: 0.10, blue: 0.15))
        .cornerRadius(3)
        .overlay(
            RoundedRectangle(cornerRadius: 3)
                .stroke(Color(red: 0.62, green: 0.74, blue: 0.84), lineWidth: 1.2)
        )
    }
}

private struct BossHPBarView: View {
    let name: String
    let fraction: Double
    let isPhase2: Bool

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(name)
                    .font(.system(size: 10.5, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .tracking(0.6)
                Spacer()
                if isPhase2 {
                    Text("PHASE 2 • CORE EXPOSED")
                        .font(.system(size: 9.5, weight: .black, design: .rounded))
                        .foregroundColor(Color(red: 1.0, green: 0.78, blue: 0.22))
                } else {
                    Text("BOSS")
                        .font(.system(size: 9.5, weight: .black, design: .rounded))
                        .foregroundColor(Color(red: 1.0, green: 0.42, blue: 0.36))
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.black.opacity(0.68))

                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: isPhase2
                                    ? [Color(red: 1.0, green: 0.24, blue: 0.10), Color(red: 1.0, green: 0.56, blue: 0.12)]
                                    : [Color(red: 0.86, green: 0.10, blue: 0.14), Color(red: 1.0, green: 0.30, blue: 0.24)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(0, geo.size.width * CGFloat(fraction)))
                        .animation(.linear(duration: 0.08), value: fraction)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color(red: 1.0, green: 0.45, blue: 0.38).opacity(0.85), lineWidth: 1.5)
                )
            }
            .frame(height: 12)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.54))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.red.opacity(0.45), lineWidth: 1)
        )
    }
}
