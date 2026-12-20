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

        engine.mainMixerNode.outputVolume = 0.38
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
        let minGap: TimeInterval
        switch effect {
        case .playerShot:
            // Smooth rhythmic throttle so high-rate LV.3/LV.4 auto-fire never overlaps or clips
            minGap = 0.115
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
        // Warm, low-mid rounded cannon pulse (soft sine + gentle 2nd harmonic, low volume, zero harsh buzz)
        buffers[.playerShot] = makeSoftCannonPulse(format: format, duration: 0.058, startFreq: 340, endFreq: 118, volume: 0.095)
        // Deeper pressurized missile whoosh-thump clearly distinct from main guns
        buffers[.missileLaunch] = makeMissileWhoosh(format: format, duration: 0.24, startFreq: 260, endFreq: 78, volume: 0.22)
        // Soft damped metallic tick for bullet impacts (replaces harsh square wave)
        buffers[.enemyHit] = makeSoftCannonPulse(format: format, duration: 0.036, startFreq: 420, endFreq: 190, volume: 0.075)
        buffers[.explosionSmall] = makeNoiseSweep(format: format, duration: 0.24, startFreq: 175, endFreq: 44, volume: 0.34, noiseMix: 0.72)
        buffers[.explosionLarge] = makeNoiseSweep(format: format, duration: 0.54, startFreq: 130, endFreq: 30, volume: 0.48, noiseMix: 0.78)
        buffers[.electricExplosion] = makeElectricZap(format: format, duration: 0.42, volume: 0.34)
        buffers[.heavyCannonShot] = makeNoiseSweep(format: format, duration: 0.18, startFreq: 165, endFreq: 52, volume: 0.26, noiseMix: 0.48)
        buffers[.pickup] = makeChime(format: format, notes: [660, 880], noteDuration: 0.065, volume: 0.24)
        buffers[.powerUp] = makeChime(format: format, notes: [523, 659, 784, 1046], noteDuration: 0.07, volume: 0.28)
        buffers[.playerHit] = makeNoiseSweep(format: format, duration: 0.26, startFreq: 220, endFreq: 60, volume: 0.42, noiseMix: 0.62)
        buffers[.bombBlast] = makeNoiseSweep(format: format, duration: 0.78, startFreq: 150, endFreq: 24, volume: 0.54, noiseMix: 0.80)
        buffers[.bossWarning] = makeChime(format: format, notes: [440, 311, 440, 311], noteDuration: 0.18, volume: 0.32)
        buffers[.laserBeam] = makeNoiseSweep(format: format, duration: 0.45, startFreq: 680, endFreq: 210, volume: 0.30, noiseMix: 0.32)
        buffers[.stageClear] = makeChime(format: format, notes: [523, 659, 784, 1046, 1318], noteDuration: 0.11, volume: 0.30)
    }

    /// Rounded low-pass arcade cannon pulse with smooth attack/decay and zero harsh high harmonics.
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
        let alpha: Float = 0.28
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = startFreq * pow(endFreq / startFreq, t)
            phase += 2.0 * Double.pi * freq / sampleRate
            let attack = Float(min(1.0, Double(i) / 70.0))
            let decay = pow(Float(1.0 - t), 1.65)
            // Fundamental sine + subtle warm 2nd harmonic
            let raw = Float(0.82 * sin(phase) + 0.18 * sin(phase * 2.0)) * attack * decay
            lpState += alpha * (raw - lpState)
            data[i] = lpState * volume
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
