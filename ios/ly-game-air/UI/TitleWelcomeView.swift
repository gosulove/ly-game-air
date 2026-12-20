import SwiftUI

struct TitleWelcomeView: View {
    let savedName: String?
    let onStartMission: (String) -> Void

    @State private var nameInput: String = ""
    @State private var isEditingName: Bool = false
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

    var body: some View {
        ZStack {
            // Subtle dark navy gradient scrim so arcade title pops over live scrolling ocean
            LinearGradient(
                colors: [
                    Color(red: 0.04, green: 0.10, blue: 0.18).opacity(0.76),
                    Color(red: 0.05, green: 0.14, blue: 0.24).opacity(0.54),
                    Color(red: 0.03, green: 0.08, blue: 0.14).opacity(0.84)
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
                .padding(.top, 14)

                Spacer()

                // Arcade Title Emblem & Hero Jet
                VStack(spacing: 14) {
                    Image("player_jet")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 116, height: 116)
                        .shadow(color: Color.cyan.opacity(0.35), radius: 14, y: 6)

                    VStack(spacing: 6) {
                        Text("AIR WAR")
                            .font(.system(size: 46, weight: .black, design: .rounded))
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
                            .tracking(4.0)
                            .shadow(color: .black.opacity(0.75), radius: 6, y: 3)

                        Text("STAGE 1 • SEA FRONT")
                            .font(.system(size: 13, weight: .heavy, design: .monospaced))
                            .foregroundColor(Color(red: 0.68, green: 0.86, blue: 1.0))
                            .tracking(2.4)
                    }
                }

                Spacer().frame(height: 36)

                // Pilot Identification Card (First Launch Name Input vs Returning Welcome Back)
                VStack(spacing: 18) {
                    if showNameField {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("NAME")
                                .font(.system(size: 11.5, weight: .black, design: .rounded))
                                .foregroundColor(Color(red: 0.72, green: 0.86, blue: 1.0))
                                .tracking(1.6)

                            TextField("Enter Pilot Name", text: $nameInput)
                                .textInputAutocapitalization(.words)
                                .disableAutocorrection(true)
                                .submitLabel(.go)
                                .focused($isTextFieldFocused)
                                .onSubmit {
                                    triggerStart()
                                }
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 13)
                                .background(Color.black.opacity(0.55))
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color(red: 0.45, green: 0.78, blue: 1.0).opacity(0.75), lineWidth: 1.5)
                                )
                        }
                    } else if let pilot = savedName {
                        VStack(spacing: 6) {
                            Text("PILOT READY")
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .foregroundColor(Color(red: 0.56, green: 0.82, blue: 1.0))
                                .tracking(2.0)

                            Text("Welcome back, \(pilot)")
                                .font(.system(size: 24, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                        }
                        .padding(.vertical, 6)
                    }

                    // Prominent Start Button
                    Button(action: triggerStart) {
                        HStack(spacing: 10) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 16, weight: .black))
                            Text("Start")
                                .font(.system(size: 20, weight: .black, design: .rounded))
                                .tracking(1.5)
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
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
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(Color.white.opacity(0.7))
                    }
                }
                .padding(22)
                .frame(maxWidth: 340)
                .background(Color(red: 0.08, green: 0.14, blue: 0.22).opacity(0.84))
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color(red: 0.56, green: 0.76, blue: 0.94).opacity(0.42), lineWidth: 1.5)
                )
                .shadow(color: .black.opacity(0.6), radius: 18, y: 8)
                .padding(.horizontal, 24)

                Spacer()

                Text("DRAG TO MOVE • AUTO-FIRE ACTIVE")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(Color.white.opacity(0.55))
                    .tracking(1.4)
                    .padding(.bottom, 22)
            }
        }
        .onAppear {
            if let existing = savedName {
                nameInput = existing
            }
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
        isTextFieldFocused = false
        isEditingName = false
        onStartMission(finalName)
    }
}
