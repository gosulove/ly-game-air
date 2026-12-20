import SwiftUI
import SpriteKit

struct SpriteKitContainer: UIViewRepresentable {
    let scene: GameScene

    func makeUIView(context: Context) -> SKView {
        let skView = SKView()
        skView.ignoresSiblingOrder = true
        skView.preferredFramesPerSecond = 120
        skView.isMultipleTouchEnabled = false
        skView.backgroundColor = UIColor(red: 0.08, green: 0.28, blue: 0.46, alpha: 1.0)
        skView.presentScene(scene)
        return skView
    }

    func updateUIView(_ uiView: SKView, context: Context) {
        if uiView.scene !== scene {
            uiView.presentScene(scene)
        }
    }
}
