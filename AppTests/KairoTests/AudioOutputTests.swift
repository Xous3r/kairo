import AVFoundation
import Foundation
import KairoEmulation
import Testing

/// Con o sin salida de audio (en CI puede no haber), un cambio de salida hace que vuelva a
/// conectar y no cierra la app.
@Test func restartsAfterConfigurationChange() async throws {
    let output = AudioOutput(resampler: AudioResampler(ring: AudioRingBuffer(capacity: 16_384)))
    try? output.start()
    NotificationCenter.default.post(name: .AVAudioEngineConfigurationChange, object: nil)
    let deadline = Date().addingTimeInterval(2)
    while output.restartCount < 1, Date() < deadline {
        try await Task.sleep(for: .milliseconds(20))
    }
    let restarts = output.restartCount
    #expect(restarts == 1)
    output.stop()
}
