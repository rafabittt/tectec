import AVFoundation
import CoreGraphics
import Testing
@testable import TecTec

@Suite("Keyboard events") struct KeyMonitorTests {
    private func event(_ code: CGKeyCode, down: Bool, repeating: Bool = false) throws -> CGEvent {
        let e = try #require(CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down))
        e.setIntegerValueField(.keyboardEventAutorepeat, value: repeating ? 1 : 0)
        return e
    }

    @Test("A key plays again even when its release was never seen (password fields hide it)")
    func missedRelease() throws {
        let monitor = KeyMonitor()
        var heard: [Bool] = []
        monitor.onKey = { _, down in heard.append(down) }
        monitor.handle(type: .keyDown, event: try event(0, down: true))
        monitor.handle(type: .keyDown, event: try event(0, down: true))
        #expect(heard == [true, true])
    }

    @Test(arguments: [(true, 1), (false, 3)])
    func heldKey(ignore: Bool, sounds: Int) throws {
        let monitor = KeyMonitor()
        monitor.ignoreRepeats = ignore
        var count = 0
        monitor.onKey = { _, down in if down { count += 1 } }
        monitor.handle(type: .keyDown, event: try event(0, down: true))
        for _ in 0..<2 { monitor.handle(type: .keyDown, event: try event(0, down: true, repeating: true)) }
        monitor.handle(type: .keyUp, event: try event(0, down: false))
        #expect(count == sounds)
    }
}

@Suite("Sound packs") struct CustomPacksTests {
    /// One second of sound and a Mechvibes config.json with the given piece for the A key.
    private func pack(_ piece: String) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let sound = SoundEngine.makeBuffer([Float](repeating: 0.1, count: 48_000))
        try AVAudioFile(forWriting: dir.appendingPathComponent("s.wav"), settings: SoundEngine.format.settings).write(from: sound)
        try Data(#"{"key_define_type":"single","sound":"s.wav","defines":{"30":\#(piece)}}"#.utf8)
            .write(to: dir.appendingPathComponent("config.json"))
        return dir
    }

    @Test("Pieces outside the recording are cut to it", arguments: [("[100, 50]", 2400), ("[500, 1e300]", 24_000), ("[-1e300, 2e300]", 48_000)])
    func piece(json: String, frames: Int) throws {
        let dir = try pack(json)
        defer { try? FileManager.default.removeItem(at: dir) }
        let got = try Int(CustomPacks.load(dir).keys[0]!.down.frameLength)
        #expect(got == frames)
    }

    @Test("A pack with nothing usable is refused, not a crash", arguments: ["[1e300, 1e300]", "[10, -5]", "[]", "null"])
    func unusable(json: String) throws {
        let dir = try pack(json)
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(throws: CustomPacks.PackError.self) { try CustomPacks.load(dir) }
    }
}

@Suite("Volume") struct VolumeTests {
    @Test func scale() {
        #expect(Volume.percent(Volume.unity) == 100)
        #expect(Volume.percent(0) == 0)
        #expect(Volume.decibels(1) == Volume.maxDB)
        #expect(abs(Volume.level(fromLinear: 1) - Volume.unity) < 0.001)
    }
}

@Suite("Sound engine") struct SoundEngineTests {
    @Test("Overlapping keys stay within stereo output range", arguments: [false, true])
    func outputPeak(headphones: Bool) throws {
        let engine = AVAudioEngine()
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2))
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
        let sound = SoundEngine(engine: engine)
        sound.headphones = headphones
        sound.pitchVariation = false
        sound.level = 1
        let click = SoundEngine.makeBuffer((0..<960).map { sin(Float($0) * 0.2) * 0.85 })
        sound.bank = SoundBank(fallback: (click, nil))
        for _ in 0..<6 { sound.play(keyCode: 0, isDown: true) }

        let output = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096))
        let status = try engine.renderOffline(4096, to: output)
        #expect(status == .success)
        let data = try #require(output.floatChannelData)
        for channel in 0..<2 {
            let samples = UnsafeBufferPointer(start: data[channel], count: Int(output.frameLength))
            #expect(samples.contains { abs($0) > 0.01 })
            #expect(samples.allSatisfy { abs($0) <= 1 })
        }
    }

    @Test("Goes quiet by itself, so the Mac can sleep, and comes back on the next key",
          .enabled(if: SoundEngine().isRunning, "needs a Mac with sound output"))
    func idlePause() async throws {
        let sound = await MainActor.run { SoundEngine(idlePause: 0.2) }
        try await Task.sleep(for: .seconds(1))
        await MainActor.run {
            #expect(!sound.isRunning)
            sound.play(buffer: SoundEngine.makeBuffer([Float](repeating: 0, count: 480)), pan: 0)
            #expect(sound.isRunning)
        }
    }
}

@Suite("English translation") struct TranslationTests {
    private static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()

    @Test("Every text in the code has an English version, once")
    func complete() throws {
        let file = Self.root.appendingPathComponent("Resources/en.lproj/Localizable.strings")
        let english = try #require(NSDictionary(contentsOf: file) as? [String: String])
        let keys = try String(contentsOf: file, encoding: .utf8).matches(of: #/(?m)^"((?:[^"\\]|\\.)*)" = /#).map { String($0.1) }
        #expect(keys.count == Set(keys).count)
        let sources = Self.root.appendingPathComponent("Sources/TecTec")
        for name in try FileManager.default.contentsOfDirectory(atPath: sources.path) where name.hasSuffix(".swift") {
            let code = try String(contentsOf: sources.appendingPathComponent(name), encoding: .utf8)
            for call in code.matches(of: #/\btr\("((?:[^"\\]|\\.)*)"/#) {
                let key = call.1.replacingOccurrences(of: "\\n", with: "\n")
                #expect(english[key] != nil, "\(name): \(key)")
            }
        }
    }
}
