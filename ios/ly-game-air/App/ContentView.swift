import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var gameState = GameState()
    @State private var scene: GameScene?
    @State private var bundle: GameDataBundle?
    @State private var loadErrorMessage: String?
    @State private var showDamageFlash = false
    @State private var savedPlayerName: String? = PlayerProfileStore().savedName
    @State private var savedAircraftId: String = PlayerProfileStore().savedAircraftId ?? "balanced_striker"

    private let profileStore = PlayerProfileStore()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(red: 0.08, green: 0.28, blue: 0.46)
                    .ignoresSafeArea()

                if let activeScene = scene {
                    SpriteKitContainer(scene: activeScene)
                        .ignoresSafeArea()

                    if gameState.phase == .title {
                        TitleWelcomeView(
                            savedName: savedPlayerName,
                            aircraftList: bundle?.aircraft.aircraft ?? [],
                            initialAircraftId: savedAircraftId
                        ) { enteredName, chosenAircraftId in
                            if let persisted = profileStore.saveName(enteredName) {
                                savedPlayerName = persisted
                                gameState.playerName = persisted
                            }
                            profileStore.saveAircraftId(chosenAircraftId)
                            savedAircraftId = chosenAircraftId
                            gameState.selectedAircraftId = chosenAircraftId
                            activeScene.beginMission(aircraftId: chosenAircraftId)
                        }
                        .transition(.opacity)
                    } else {
                        // Subtle red edge flash when player takes damage
                        if showDamageFlash {
                            Rectangle()
                                .stroke(Color.red.opacity(0.65), lineWidth: 18)
                                .ignoresSafeArea()
                                .allowsHitTesting(false)
                                .transition(.opacity)
                        }

                        let combatButtonsEnabled = !gameState.isPaused
                            && (gameState.phase == .playing
                                || gameState.phase == .bossWarning
                                || gameState.phase == .bossBattle)

                        // Top Arcade HUD + Symmetrical Bottom-Left BOMB & Bottom-Right ULTRA CANNON Buttons
                        VStack(spacing: 0) {
                            HUDView(gameState: gameState) {
                                activeScene.setGamePaused(true)
                            }

                            Spacer()

                            HStack(alignment: .bottom) {
                                BombButtonView(
                                    bombCount: gameState.bombCount,
                                    isEnabled: combatButtonsEnabled
                                ) {
                                    activeScene.triggerBomb()
                                }
                                .padding(.leading, 18)
                                .padding(.bottom, 16)

                                Spacer()

                                UltraCannonButtonView(
                                    chargeFraction: gameState.ultraChargeFraction,
                                    chargePercentage: gameState.ultraChargePercentage,
                                    isReady: gameState.isUltraCannonReady,
                                    isFiring: gameState.isUltraCannonActive,
                                    remainingFraction: gameState.ultraRemainingFraction,
                                    isEnabled: combatButtonsEnabled
                                ) {
                                    activeScene.triggerUltraCannon()
                                }
                                .padding(.trailing, 18)
                                .padding(.bottom, 16)
                            }
                        }

                        // Boss Warning Banner
                        if gameState.phase == .bossWarning {
                            BossWarningOverlay(
                                bossDisplayName: "\(gameState.bossName) (\(gameState.bossCodeName))"
                            )
                        }

                        // Pause Overlay
                        if gameState.isPaused && gameState.phase != .stageClear && gameState.phase != .gameOver {
                            PauseOverlayView(
                                gameState: gameState,
                                onResume: {
                                    activeScene.setGamePaused(false)
                                },
                                onRestart: {
                                    activeScene.startNewStage()
                                },
                                onToggleMute: {
                                    gameState.isMuted.toggle()
                                    ArcadeAudioEngine.shared.isMuted = gameState.isMuted
                                },
                                onChangeAircraft: {
                                    activeScene.prepareTitleScreen()
                                }
                            )
                        }

                        // Stage Clear Modal
                        if gameState.phase == .stageClear {
                            StageClearView(
                                gameState: gameState,
                                onPlayAgain: {
                                    activeScene.startNewStage()
                                },
                                onChangeAircraft: {
                                    activeScene.prepareTitleScreen()
                                }
                            )
                        }

                        // Game Over Modal
                        if gameState.phase == .gameOver {
                            GameOverView(
                                gameState: gameState,
                                onRetry: {
                                    activeScene.startNewStage()
                                },
                                onChangeAircraft: {
                                    activeScene.prepareTitleScreen()
                                }
                            )
                        }
                    }
                } else if let error = loadErrorMessage {
                    VStack(spacing: 12) {
                        Text("CONFIG LOAD ERROR")
                            .font(.headline)
                            .foregroundColor(.red)
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                }
            }
            .animation(.easeInOut(duration: 0.25), value: gameState.phase == .title)
            .onAppear {
                initializeGameIfNeeded(viewSize: geo.size)
            }
            .onChange(of: gameState.damageFlashCounter) { _, _ in
                withAnimation(.easeIn(duration: 0.05)) {
                    showDamageFlash = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                    withAnimation(.easeOut(duration: 0.18)) {
                        showDamageFlash = false
                    }
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase != .active,
                   let activeScene = scene,
                   gameState.phase == .playing || gameState.phase == .bossBattle || gameState.phase == .bossWarning {
                    activeScene.setGamePaused(true)
                }
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }

    private func initializeGameIfNeeded(viewSize: CGSize) {
        guard scene == nil else { return }
        savedPlayerName = profileStore.savedName
        gameState.playerName = savedPlayerName ?? ""
        do {
            let loadedBundle = try ConfigLoader.shared.loadStageBundle(levelFile: "level_01")
            self.bundle = loadedBundle
            let initialAircraft = profileStore.savedAircraftId ?? loadedBundle.aircraft.defaultAircraftId
            savedAircraftId = initialAircraft
            gameState.selectedAircraftId = initialAircraft

            let baseHeight = CGFloat(loadedBundle.gameConfig.designCanvas.height)
            let baseWidth = CGFloat(loadedBundle.gameConfig.designCanvas.width)
            let aspect = (viewSize.height > 1) ? (viewSize.width / viewSize.height) : (baseWidth / baseHeight)
            let logicalWidth = max(baseWidth, round(baseHeight * aspect))
            let logicalSize = CGSize(width: logicalWidth, height: baseHeight)

            let createdScene = GameScene(size: logicalSize, bundle: loadedBundle, gameState: gameState)
            self.scene = createdScene
        } catch {
            self.loadErrorMessage = error.localizedDescription
        }
    }
}
