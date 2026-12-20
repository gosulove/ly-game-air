import Foundation
import AVFoundation

/// Lightweight procedural arcade sound effect synthesizer using AVAudioEngine.
/// Requires zero external audio assets and gracefully respects silent mode and mute state.
final class ArcadeAudioEngine {
    static let shared = ArcadeAudioEngine()

    enum SoundEffect {
        case playerShot
        case missileLaunch
        case enemyHit
        case explosionSmall
        case explosionLarge
        case pickup
        case powerUp
        case playerHit
        case bombBlast
        case bossWarning
        case laserBeam
        case stageClear
    }

    private let engine = AVAudioEngine()
    private let sampleRate: Double = 44100.0
    private var players: [AVAudioPlayerNode] = []
    private var nextPlayerIndex = 0
    private var buffers: [SoundEffect: AVAudioPCMBuffer] = [:]
    private var isSetup = false
    private var lastPlayedTime: [SoundEffect: TimeInterval] = [:]

    var isMuted: Bool = false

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

        engine.mainMixerNode.outputVolume = 0.42
        buildBuffers(format: format)

        do {
            try engine.start()
        } catch {
            // Audio is non-critical; fail silently if audio hardware is unavailable.
        }
    }

    func play(_ effect: SoundEffect) {
        guard !isMuted else { return }
        prepareIfNeeded()
        guard engine.isRunning, let buffer = buffers[effect], !players.isEmpty else { return }

        let now = ProcessInfo.processInfo.systemUptime
        let minGap: TimeInterval = (effect == .playerShot || effect == .enemyHit) ? 0.065 : 0.03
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
        buffers[.playerShot] = makeTone(format: format, duration: 0.055, startFreq: 1120, endFreq: 420, volume: 0.16, wave: .triangle)
        buffers[.missileLaunch] = makeNoiseSweep(format: format, duration: 0.20, startFreq: 520, endFreq: 180, volume: 0.26, noiseMix: 0.55)
        buffers[.enemyHit] = makeTone(format: format, duration: 0.04, startFreq: 680, endFreq: 260, volume: 0.14, wave: .square)
        buffers[.explosionSmall] = makeNoiseSweep(format: format, duration: 0.24, startFreq: 190, endFreq: 48, volume: 0.36, noiseMix: 0.78)
        buffers[.explosionLarge] = makeNoiseSweep(format: format, duration: 0.52, startFreq: 140, endFreq: 32, volume: 0.50, noiseMix: 0.82)
        buffers[.pickup] = makeChime(format: format, notes: [660, 880], noteDuration: 0.065, volume: 0.26)
        buffers[.powerUp] = makeChime(format: format, notes: [523, 659, 784, 1046], noteDuration: 0.07, volume: 0.30)
        buffers[.playerHit] = makeNoiseSweep(format: format, duration: 0.26, startFreq: 240, endFreq: 65, volume: 0.45, noiseMix: 0.65)
        buffers[.bombBlast] = makeNoiseSweep(format: format, duration: 0.75, startFreq: 160, endFreq: 26, volume: 0.58, noiseMix: 0.85)
        buffers[.bossWarning] = makeChime(format: format, notes: [440, 311, 440, 311], noteDuration: 0.18, volume: 0.34)
        buffers[.laserBeam] = makeNoiseSweep(format: format, duration: 0.45, startFreq: 860, endFreq: 240, volume: 0.36, noiseMix: 0.35)
        buffers[.stageClear] = makeChime(format: format, notes: [523, 659, 784, 1046, 1318], noteDuration: 0.11, volume: 0.32)
    }

    private enum WaveType {
        case sine, square, triangle
    }

    private func makeTone(
        format: AVAudioFormat,
        duration: Double,
        startFreq: Double,
        endFreq: Double,
        volume: Float,
        wave: WaveType
    ) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(duration * sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frameCount

        var phase = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = startFreq + (endFreq - startFreq) * t
            phase += 2.0 * Double.pi * freq / sampleRate
            let env = Float(1.0 - t) * Float(min(1.0, Double(i) / 40.0))
            let raw: Double
            switch wave {
            case .sine:
                raw = sin(phase)
            case .square:
                raw = sin(phase) >= 0 ? 1.0 : -1.0
            case .triangle:
                raw = (2.0 / Double.pi) * asin(sin(phase))
            }
            data[i] = Float(raw) * env * volume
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
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = startFreq + (endFreq - startFreq) * t
            phase += 2.0 * Double.pi * freq / sampleRate
            seed = seed &* 1664525 &+ 1013904223
            let noise = Float(Int32(bitPattern: seed)) / Float(Int32.max)
            let tone = Float(sin(phase))
            let env = pow(Float(1.0 - t), 1.45)
            data[i] = (tone * (1.0 - noiseMix) + noise * noiseMix) * env * volume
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
