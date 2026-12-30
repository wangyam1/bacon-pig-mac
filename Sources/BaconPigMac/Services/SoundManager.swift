import AVFoundation
import Foundation

final class SoundManager {
    static let shared = SoundManager()

    private var players: [String: [AVAudioPlayer]] = [:]
    private var cursor: [String: Int] = [:]
    private let lock = NSLock()

    private init() {
        preload(filename: "keyboard.wav", voices: 6)
        preload(filename: "mouse.wav", voices: 4)
        preload(filename: "wood-tap.wav", voices: 4)
        preload(filename: "focus-complete.wav", voices: 2)
    }

    private func preload(filename: String, voices: Int) {
        guard let url = AssetManager.shared.soundURL(named: filename) else { return }
        var pool: [AVAudioPlayer] = []
        for _ in 0..<voices {
            if let player = try? AVAudioPlayer(contentsOf: url) {
                player.prepareToPlay()
                pool.append(player)
            }
        }
        if !pool.isEmpty {
            players[filename] = pool
            cursor[filename] = 0
        }
    }

    func play(_ filename: String, volume: Double = 0.75) {
        lock.lock()
        defer { lock.unlock() }
        guard let pool = players[filename], !pool.isEmpty else {
            preload(filename: filename, voices: 2)
            return
        }
        let idx = (cursor[filename] ?? 0) % pool.count
        cursor[filename] = idx + 1
        let player = pool[idx]
        player.volume = Float(max(0.0, min(1.0, volume)))
        player.currentTime = 0
        player.play()
    }

    func playKeyboard(volume: Double) {
        play("keyboard.wav", volume: volume)
    }

    func playMouse(volume: Double) {
        play("mouse.wav", volume: volume)
    }

    func playWoodTap() {
        play("wood-tap.wav", volume: 0.85)
    }

    func playFocusComplete() {
        play("focus-complete.wav", volume: 0.9)
    }
}
