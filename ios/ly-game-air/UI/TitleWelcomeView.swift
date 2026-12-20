import SwiftUI

struct TitleWelcomeView: View {
    let savedName: String?
    let aircraftList: [AircraftCatalog.AircraftDefinition]
    let initialAircraftId: String
    let onStartMission: (String, String) -> Void

    @State private var nameInput: String = ""
    @State private var isEditingName: Bool = false
    @State private var selectedAircraftId: String = ""
    @FocusState private var isTextFieldFocused: Bool

    private var showNameField: Bool {
        savedName == nil || isEditingName
    }

    private var trimmedName: String {
        nameInput.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canStart: Bool {
        if showNameField {
            return !trimmedName.isEmpty
        }
        return savedName != nil
    }

    private var selectedAircraft: AircraftCatalog.AircraftDefinition? {
        aircraftList.first(where: { $0.id == selectedAircraftId }) ?? aircraftList.first
    }

    var body: some View {
        ZStack {
            // Subtle dark navy gradient scrim so arcade UI pops over live scrolling ocean
            LinearGradient(
                colors: [
                    Color(red: 0.04, green: 0.10, blue: 0.18).opacity(0.78),
                    Color(red: 0.05, green: 0.13, blue: 0.23).opacity(0.62),
                    Color(red: 0.03, green: 0.08, blue: 0.14).opacity(0.88)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top-right subtle Change Name button when returning player has a saved name
                HStack {
                    Spacer()
                    if let existing = savedName, !isEditingName {
                        Button(action: {
                            nameInput = existing
                            isEditingName = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                isTextFieldFocused = true
                            }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "pencil")
                                    .font(.system(size: 11, weight: .bold))
                                Text("Change Name")
                                    .font(.system(size: 11.5, weight: .bold, design: .rounded))
                            }
                            .foregroundColor(Color(red: 0.78, green: 0.88, blue: 0.98))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.45))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)

                Spacer(minLength: 6)

                // Personal Creator Badge ("BY 冬天梁") — Home Screen Only, centered above AIR WAR
                VStack(spacing: 6) {
                    Image("creator_badge")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 118, height: 118)
                        .shadow(color: Color(red: 0.03, green: 0.12, blue: 0.28).opacity(0.85), radius: 14, y: 4)
                        .shadow(color: Color(red: 0.24, green: 0.62, blue: 0.96).opacity(0.32), radius: 10, y: 0)
                        .accessibilityLabel("Thanks for Playing, By 冬天梁")

                    Text("AIR WAR")
                        .font(.system(size: 36, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    Color(red: 1.0, green: 0.96, blue: 0.78),
                                    Color(red: 1.0, green: 0.78, blue: 0.22)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .tracking(3.6)
                        .shadow(color: .black.opacity(0.75), radius: 6, y: 3)

                    Text("STAGE 1 • SEA FRONT")
                        .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(Color(red: 0.68, green: 0.86, blue: 1.0))
                        .tracking(2.2)
                }

                Spacer(minLength: 10)

                // Main Arcade Mission Card (Name/Welcome + 3-Jet Hangar Selector + Start Button)
                VStack(spacing: 14) {
                    // 1) Pilot Identity Section
                    if showNameField {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("NAME")
                                .font(.system(size: 11, weight: .black, design: .rounded))
                                .foregroundColor(Color(red: 0.72, green: 0.86, blue: 1.0))
                                .tracking(1.6)

                            TextField("Enter Pilot Name", text: $nameInput)
                                .textInputAutocapitalization(.words)
                                .disableAutocorrection(true)
                                .submitLabel(.done)
                                .focused($isTextFieldFocused)
                                .onSubmit {
                                    isTextFieldFocused = false
                                }
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 10)
                                .background(Color.black.opacity(0.55))
                                .cornerRadius(11)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11)
                                        .stroke(Color(red: 0.45, green: 0.78, blue: 1.0).opacity(0.75), lineWidth: 1.4)
                                )
                        }
                    } else if let pilot = savedName {
                        VStack(spacing: 3) {
                            Text("PILOT READY")
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                .foregroundColor(Color(red: 0.56, green: 0.82, blue: 1.0))
                                .tracking(2.0)

                            Text("Welcome back, \(pilot)")
                                .font(.system(size: 21, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                        }
                    }

                    // 2) Selectable 3-Aircraft Hangar
                    if !aircraftList.isEmpty {
                        VStack(spacing: 10) {
                            HStack {
                                Text("SELECT AIRCRAFT")
                                    .font(.system(size: 10.5, weight: .black, design: .monospaced))
                                    .foregroundColor(Color(red: 0.70, green: 0.86, blue: 1.0))
                                    .tracking(1.6)
                                Spacer()
                                if let jet = selectedAircraft {
                                    Text(jet.roleTag)
                                        .font(.system(size: 10, weight: .black, design: .monospaced))
                                        .foregroundColor(accentColor(for: jet))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(accentColor(for: jet).opacity(0.16))
                                        .clipShape(Capsule())
                                }
                            }

                            HStack(spacing: 9) {
                                ForEach(aircraftList) { jet in
                                    let isSelected = (jet.id == selectedAircraft?.id)
                                    let accent = accentColor(for: jet)
                                    Button(action: {
                                        isTextFieldFocused = false
                                        withAnimation(.spring(response: 0.24, dampingFraction: 0.78)) {
                                            selectedAircraftId = jet.id
                                        }
                                    }) {
                                        VStack(spacing: 6) {
                                            Image(jet.sprite)
                                                .resizable()
                                                .scaledToFit()
                                                .frame(height: 66)
                                                .shadow(
                                                    color: isSelected ? accent.opacity(0.65) : .black.opacity(0.45),
                                                    radius: isSelected ? 10 : 4,
                                                    y: 2
                                                )

                                            Text(shortTitle(for: jet))
                                                .font(.system(size: 10.5, weight: .black, design: .rounded))
                                                .foregroundColor(isSelected ? .white : Color.white.opacity(0.68))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.72)
                                        }
                                        .padding(.vertical, 9)
                                        .padding(.horizontal, 6)
                                        .frame(maxWidth: .infinity)
                                        .background(
                                            RoundedRectangle(cornerRadius: 13)
                                                .fill(
                                                    isSelected
                                                        ? accent.opacity(0.20)
                                                        : Color.black.opacity(0.38)
                                                )
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 13)
                                                .stroke(
                                                    isSelected ? accent : Color.white.opacity(0.16),
                                                    lineWidth: isSelected ? 2.0 : 1.0
                                                )
                                        )
                                        .scaleEffect(isSelected ? 1.03 : 0.97)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            // Selected Aircraft Specs (Speed / Firepower / Armor + Weapon Summary)
                            if let jet = selectedAircraft {
                                let accent = accentColor(for: jet)
                                VStack(spacing: 7) {
                                    HStack(alignment: .firstTextBaseline) {
                                        Text(jet.displayName)
                                            .font(.system(size: 14, weight: .black, design: .rounded))
                                            .foregroundColor(.white)
                                        Spacer()
                                        Text("HP \(jet.maxHP)")
                                            .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                            .foregroundColor(Color(red: 0.50, green: 0.95, blue: 0.56))
                                    }

                                    VStack(spacing: 5) {
                                        AircraftStatBarRow(label: "SPEED", value: jet.speedRating, tint: Color(red: 0.32, green: 0.84, blue: 1.0))
                                        AircraftStatBarRow(label: "FIREPOWER", value: jet.firepowerRating, tint: Color(red: 1.0, green: 0.58, blue: 0.22))
                                        AircraftStatBarRow(label: "ARMOR", value: jet.armorRating, tint: Color(red: 0.44, green: 0.92, blue: 0.52))
                                    }

                                    HStack(spacing: 5) {
                                        Image(systemName: "scope")
                                            .font(.system(size: 10.5, weight: .bold))
                                            .foregroundColor(accent)
                                        Text(jet.weaponSummary)
                                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                            .foregroundColor(Color(red: 0.86, green: 0.93, blue: 1.0))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                        Spacer()
                                    }
                                    .padding(.top, 2)
                                }
                                .padding(12)
                                .background(Color.black.opacity(0.42))
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(accent.opacity(0.32), lineWidth: 1)
                                )
                            }
                        }
                    }

                    // 3) Prominent Start Button
                    Button(action: triggerStart) {
                        HStack(spacing: 10) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 15, weight: .black))
                            Text("Start")
                                .font(.system(size: 19, weight: .black, design: .rounded))
                                .tracking(1.5)
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: canStart
                                    ? [Color(red: 1.0, green: 0.88, blue: 0.28), Color(red: 0.96, green: 0.62, blue: 0.12)]
                                    : [Color.gray.opacity(0.45), Color.gray.opacity(0.35)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .cornerRadius(14)
                        .shadow(color: canStart ? Color.orange.opacity(0.48) : .clear, radius: 10, y: 4)
                    }
                    .disabled(!canStart)

                    if isEditingName, savedName != nil {
                        Button("Cancel") {
                            isEditingName = false
                            isTextFieldFocused = false
                        }
                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                        .foregroundColor(Color.white.opacity(0.7))
                    }
                }
                .padding(18)
                .frame(maxWidth: 360)
                .background(Color(red: 0.08, green: 0.14, blue: 0.22).opacity(0.86))
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color(red: 0.56, green: 0.76, blue: 0.94).opacity(0.42), lineWidth: 1.5)
                )
                .shadow(color: .black.opacity(0.6), radius: 18, y: 8)
                .padding(.horizontal, 18)

                Spacer(minLength: 10)

                Text("DRAG TO MOVE • AUTO-FIRE • ULTRA CANNON READY")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundColor(Color.white.opacity(0.55))
                    .tracking(1.1)
                    .padding(.bottom, 16)
            }
        }
        .onAppear {
            if let existing = savedName {
                nameInput = existing
            }
            if selectedAircraftId.isEmpty {
                selectedAircraftId = initialAircraftId
            }
        }
    }

    private func shortTitle(for jet: AircraftCatalog.AircraftDefinition) -> String {
        switch jet.id {
        case "balanced_striker": return "STRIKER"
        case "red_phoenix": return "PHOENIX"
        case "heavy_bomber": return "BOMBER"
        default: return jet.displayName
        }
    }

    private func accentColor(for jet: AircraftCatalog.AircraftDefinition) -> Color {
        switch jet.id {
        case "red_phoenix":
            return Color(red: 1.0, green: 0.42, blue: 0.36)
        case "heavy_bomber":
            return Color(red: 0.98, green: 0.80, blue: 0.22)
        default:
            return Color(red: 0.32, green: 0.80, blue: 1.0)
        }
    }

    private func triggerStart() {
        let finalName: String
        if showNameField {
            guard !trimmedName.isEmpty else { return }
            finalName = trimmedName
        } else if let existing = savedName {
            finalName = existing
        } else {
            return
        }
        let chosenAircraft = selectedAircraft?.id ?? initialAircraftId
        isTextFieldFocused = false
        isEditingName = false
        onStartMission(finalName, chosenAircraft)
    }
}

private struct AircraftStatBarRow: View {
    let label: String
    let value: Int
    let tint: Color

    var body: some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                .foregroundColor(Color.white.opacity(0.76))
                .frame(width: 66, alignment: .leading)

            HStack(spacing: 2.5) {
                ForEach(1...10, id: \.self) { seg in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(seg <= value ? tint : Color.white.opacity(0.14))
                        .frame(height: 6.5)
                }
            }

            Text("\(value)/10")
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundColor(.white)
                .frame(width: 30, alignment: .trailing)
        }
    }
}
