import Foundation
import AVFoundation

/// Lightweight procedural arcade sound effect synthesizer using AVAudioEngine.
/// Tuned for warm, non-fatiguing arcade cannon punches, deeper homing missile launches,
/// and throttled rapid-fire playback without audio clipping.
final class ArcadeAudioEngine {
    static let shared = ArcadeAudioEngine()

    enum SoundEffect {
        case playerShot
        case missileLaunch
        case enemyHit
        case explosionSmall
        case explosionLarge
        case electricExplosion
        case heavyCannonShot
        case pickup
        case powerUp
        case playerHit
        case bombBlast
        case bossWarning
        case laserBeam
        case ultraCannon
        case ultraReady
        case stageClear
    }

    private let engine = AVAudioEngine()
    private let sampleRate: Double = 44100.0
    private var players: [AVAudioPlayerNode] = []
    private var nextPlayerIndex = 0
    private var buffers: [SoundEffect: AVAudioPCMBuffer] = [:]
    private var isSetup = false
    private var lastPlayedTime: [SoundEffect: TimeInterval] = [:]

    private var bgmPlayer: AVAudioPlayer?
    private var currentBGMName: String?
    private let bgmDefaultVolume: Float = 0.50

    var isMuted: Bool = false {
        didSet {
            bgmPlayer?.volume = isMuted ? 0.0 : bgmDefaultVolume
        }
    }

    private init() {}

    func prepareIfNeeded() {
        guard !isSetup else { return }
        isSetup = true

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            return
        }

        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else {
            return
        }

        for _ in 0..<8 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            players.append(node)
        }

        engine.mainMixerNode.outputVolume = 0.62
        buildBuffers(format: format)

        do {
            try engine.start()
        } catch {
            // Audio is non-critical; fail silently if audio hardware is unavailable.
        }
    }

    // MARK: - Background Music (BGM) Playback

    /// Starts (or restarts) stage BGM cleanly from 0:00 with infinite looping.
    func startBGMFromBeginning(resourceName: String = "bgm_stage1", fileExtension: String = "mp3") {
        prepareIfNeeded()

        if bgmPlayer == nil || currentBGMName != resourceName {
            guard let url = Self.resolveAudioURL(resourceName: resourceName, fileExtension: fileExtension) else {
                return
            }
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.numberOfLoops = -1
                player.volume = isMuted ? 0.0 : bgmDefaultVolume
                player.prepareToPlay()
                bgmPlayer = player
                currentBGMName = resourceName
            } catch {
                return
            }
        }

        guard let player = bgmPlayer else { return }
        player.stop()
        player.currentTime = 0
        player.numberOfLoops = -1
        player.volume = isMuted ? 0.0 : bgmDefaultVolume
        player.prepareToPlay()
        player.play()
    }

    func pauseBGM() {
        guard let player = bgmPlayer, player.isPlaying else { return }
        player.pause()
    }

    func resumeBGM() {
        guard let player = bgmPlayer, !player.isPlaying else { return }
        player.volume = isMuted ? 0.0 : bgmDefaultVolume
        player.play()
    }

    func stopBGM() {
        guard let player = bgmPlayer else { return }
        player.stop()
        player.currentTime = 0
    }

    static func resolveAudioURL(
        resourceName: String,
        fileExtension: String = "mp3",
        bundle: Bundle = .main
    ) -> URL? {
        return bundle.url(forResource: resourceName, withExtension: fileExtension, subdirectory: "Audio")
            ?? bundle.url(forResource: resourceName, withExtension: fileExtension)
    }

    func play(_ effect: SoundEffect) {
        guard !isMuted else { return }
        prepareIfNeeded()
        guard engine.isRunning, let buffer = buffers[effect], !players.isEmpty else { return }

        let now = ProcessInfo.processInfo.systemUptime
        let minGap: TimeInterval
        switch effect {
        case .playerShot:
            // Smooth rhythmic throttle so rapid auto-fire stays crisp and never clips
            minGap = 0.11
        case .enemyHit:
            minGap = 0.085
        case .missileLaunch:
            minGap = 0.14
        default:
            minGap = 0.035
        }

        if let prev = lastPlayedTime[effect], now - prev < minGap {
            return
        }
        lastPlayedTime[effect] = now

        let player = players[nextPlayerIndex]
        nextPlayerIndex = (nextPlayerIndex + 1) % players.count
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }

    private func buildBuffers(format: AVAudioFormat) {
        // Warm, full-bodied low-mid arcade cannon pulse (louder & punchier, zero harsh buzz)
        buffers[.playerShot] = makeSoftCannonPulse(format: format, duration: 0.064, startFreq: 355, endFreq: 115, volume: 0.24)
        // Deeper pressurized missile whoosh-thump clearly distinct from main guns
        buffers[.missileLaunch] = makeMissileWhoosh(format: format, duration: 0.24, startFreq: 260, endFreq: 78, volume: 0.30)
        // Soft damped metallic tick for bullet impacts
        buffers[.enemyHit] = makeSoftCannonPulse(format: format, duration: 0.038, startFreq: 420, endFreq: 190, volume: 0.13)
        buffers[.explosionSmall] = makeNoiseSweep(format: format, duration: 0.24, startFreq: 175, endFreq: 44, volume: 0.36, noiseMix: 0.72)
        buffers[.explosionLarge] = makeNoiseSweep(format: format, duration: 0.54, startFreq: 130, endFreq: 30, volume: 0.50, noiseMix: 0.78)
        buffers[.electricExplosion] = makeElectricZap(format: format, duration: 0.42, volume: 0.36)
        buffers[.heavyCannonShot] = makeNoiseSweep(format: format, duration: 0.18, startFreq: 165, endFreq: 52, volume: 0.28, noiseMix: 0.48)
        buffers[.pickup] = makeChime(format: format, notes: [660, 880], noteDuration: 0.065, volume: 0.26)
        buffers[.powerUp] = makeChime(format: format, notes: [523, 659, 784, 1046], noteDuration: 0.07, volume: 0.30)
        buffers[.playerHit] = makeNoiseSweep(format: format, duration: 0.26, startFreq: 220, endFreq: 60, volume: 0.44, noiseMix: 0.62)
        buffers[.bombBlast] = makeNoiseSweep(format: format, duration: 0.78, startFreq: 150, endFreq: 24, volume: 0.56, noiseMix: 0.80)
        buffers[.bossWarning] = makeChime(format: format, notes: [440, 311, 440, 311], noteDuration: 0.18, volume: 0.34)
        buffers[.laserBeam] = makeNoiseSweep(format: format, duration: 0.45, startFreq: 680, endFreq: 210, volume: 0.32, noiseMix: 0.32)
        buffers[.ultraCannon] = makeUltraCannonBeamRoar(format: format, duration: 1.05, volume: 0.56)
        buffers[.ultraReady] = makeChime(format: format, notes: [587, 784, 1175], noteDuration: 0.085, volume: 0.34)
        buffers[.stageClear] = makeChime(format: format, notes: [523, 659, 784, 1046, 1318], noteDuration: 0.11, volume: 0.32)
    }

    /// Powerful layered plasma energy roar for the 3-second ULTRA CANNON ultimate beam.
    private func makeUltraCannonBeamRoar(
        format: AVAudioFormat,
        duration: Double,
        volume: Float
    ) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var subPhase = 0.0
        var carrierPhase = 0.0
        var modPhase = 0.0
        var seed: UInt32 = 0x7A31C9B5
        var lpNoise: Float = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            // Deep turbine sub-bass + resonant sweeping beam harmonic + subtle crackle
            let subFreq = 92.0 + 26.0 * sin(2.0 * Double.pi * 3.5 * t)
            let carrierFreq = 260.0 + 140.0 * (1.0 - t * 0.35) + 45.0 * sin(2.0 * Double.pi * 14.0 * t)
            subPhase += 2.0 * Double.pi * subFreq / sampleRate
            carrierPhase += 2.0 * Double.pi * carrierFreq / sampleRate
            modPhase += 2.0 * Double.pi * 32.0 / sampleRate

            seed = seed &* 1664525 &+ 1013904223
            let white = Float(Int32(bitPattern: seed)) / Float(Int32.max)
            lpNoise += 0.20 * (white - lpNoise)

            let attack = Float(min(1.0, t / 0.05))
            let release = Float(min(1.0, (1.0 - t) / 0.14))
            let env = attack * release

            let sub = Float(sin(subPhase)) * 0.48
            let harmonic = Float(sin(carrierPhase) * (0.72 + 0.28 * sin(modPhase))) * 0.34
            let crackle = lpNoise * 0.36
            let mixed = tanhf((sub + harmonic + crackle) * 1.35)
            data[i] = mixed * env * volume
        }
        return buffer
    }

    /// Rounded low-pass arcade cannon pulse with crisp punch and soft-clipping protection.
    private func makeSoftCannonPulse(
        format: AVAudioFormat,
        duration: Double,
        startFreq: Double,
        endFreq: Double,
        volume: Float
    ) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var phase = 0.0
        var lpState: Float = 0.0
        let alpha: Float = 0.34
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = startFreq * pow(endFreq / startFreq, t)
            phase += 2.0 * Double.pi * freq / sampleRate
            let attack = Float(min(1.0, Double(i) / 36.0))
            let decay = pow(Float(1.0 - t), 1.50)
            // Fundamental sine + warm 2nd harmonic + gentle punch drive
            let raw = Float(0.76 * sin(phase) + 0.24 * sin(phase * 2.0)) * attack * decay
            lpState += alpha * (raw - lpState)
            let shaped = tanhf(lpState * 1.45)
            data[i] = shaped * volume
        }
        return buffer
    }

    /// Deep pressurized whoosh-thump for LV.4 homing missiles.
    private func makeMissileWhoosh(
        format: AVAudioFormat,
        duration: Double,
        startFreq: Double,
        endFreq: Double,
        volume: Float
    ) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var phase = 0.0
        var seed: UInt32 = 0x9E3779B9
        var lpNoise: Float = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = startFreq * pow(endFreq / startFreq, t)
            phase += 2.0 * Double.pi * freq / sampleRate

            seed = seed &* 1664525 &+ 1013904223
            let white = Float(Int32(bitPattern: seed)) / Float(Int32.max)
            // Soft low-passed air whoosh
            lpNoise += 0.14 * (white - lpNoise)

            let thump = Float(sin(phase)) * pow(Float(1.0 - t), 1.8)
            let whooshEnv = Float(min(1.0, t * 7.0)) * pow(Float(1.0 - t), 1.25)
            data[i] = (thump * 0.55 + lpNoise * whooshEnv * 0.85) * volume
        }
        return buffer
    }

    /// Crackling electric discharge sound for Power Station destruction.
    private func makeElectricZap(
        format: AVAudioFormat,
        duration: Double,
        volume: Float
    ) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var phase = 0.0
        var seed: UInt32 = 0x51A7F3C1
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let mod = sin(2.0 * Double.pi * 42.0 * t)
            let freq = 260.0 + 180.0 * mod * (1.0 - t)
            phase += 2.0 * Double.pi * freq / sampleRate
            seed = seed &* 1664525 &+ 1013904223
            let spark = Float(Int32(bitPattern: seed)) / Float(Int32.max)
            let burst = (Int(t * 28.0) % 2 == 0) ? Float(1.0) : Float(0.35)
            let env = pow(Float(1.0 - t), 1.35) * burst
            data[i] = (Float(sin(phase)) * 0.65 + spark * 0.35) * env * volume
        }
        return buffer
    }

    private func makeNoiseSweep(
        format: AVAudioFormat,
        duration: Double,
        startFreq: Double,
        endFreq: Double,
        volume: Float,
        noiseMix: Float
    ) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var phase = 0.0
        var seed: UInt32 = 0x12345678
        var lpNoise: Float = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = startFreq + (endFreq - startFreq) * t
            phase += 2.0 * Double.pi * freq / sampleRate
            seed = seed &* 1664525 &+ 1013904223
            let rawNoise = Float(Int32(bitPattern: seed)) / Float(Int32.max)
            lpNoise += 0.26 * (rawNoise - lpNoise)
            let tone = Float(sin(phase))
            let env = pow(Float(1.0 - t), 1.45)
            data[i] = (tone * (1.0 - noiseMix) + lpNoise * noiseMix) * env * volume
        }
        return buffer
    }

    private func makeChime(
        format: AVAudioFormat,
        notes: [Double],
        noteDuration: Double,
        volume: Float
    ) -> AVAudioPCMBuffer? {
        let totalDuration = Double(notes.count) * noteDuration
        let frameCount = AVAudioFrameCount(totalDuration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        let framesPerNote = max(1, Int(noteDuration * sampleRate))
        var phase = 0.0
        for i in 0..<Int(frameCount) {
            let noteIdx = min(notes.count - 1, i / framesPerNote)
            let localT = Double(i % framesPerNote) / Double(framesPerNote)
            let freq = notes[noteIdx]
            phase += 2.0 * Double.pi * freq / sampleRate
            let env = Float(1.0 - localT * 0.75)
            data[i] = Float(sin(phase)) * env * volume
        }
        return buffer
    }
}
