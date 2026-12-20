import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var gameState = GameState()
    @State private var scene: GameScene?
    @State private var bundle: GameDataBundle?
    @State private var loadErrorMessage: String?
    @State private var showDamageFlash = false
    @State private var savedPlayerName: String? = PlayerProfileStore().savedName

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
                        TitleWelcomeView(savedName: savedPlayerName) { enteredName in
                            if let persisted = profileStore.saveName(enteredName) {
                                savedPlayerName = persisted
                                gameState.playerName = persisted
                            }
                            activeScene.beginMission()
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

                        // Top Arcade HUD + Bottom-Left BOMB Button
                        VStack(spacing: 0) {
                            HUDView(gameState: gameState) {
                                activeScene.setGamePaused(true)
                            }

                            Spacer()

                            HStack {
                                BombButtonView(
                                    bombCount: gameState.bombCount,
                                    isEnabled: !gameState.isPaused
                                        && (gameState.phase == .playing
                                            || gameState.phase == .bossWarning
                                            || gameState.phase == .bossBattle)
                                ) {
                                    activeScene.triggerBomb()
                                }
                                .padding(.leading, 18)
                                .padding(.bottom, 16)

                                Spacer()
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
                                }
                            )
                        }

                        // Stage Clear Modal
                        if gameState.phase == .stageClear {
                            StageClearView(gameState: gameState) {
                                activeScene.startNewStage()
                            }
                        }

                        // Game Over Modal
                        if gameState.phase == .gameOver {
                            GameOverView(gameState: gameState) {
                                activeScene.startNewStage()
                            }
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
