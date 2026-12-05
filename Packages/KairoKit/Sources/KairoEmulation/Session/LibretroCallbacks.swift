import LibretroC
import os

/// La sesión que atienden las funciones de C. El núcleo las llama sin contexto, así que hay
/// una sola a la vez. Se suelta sola si la sesión se libera sin cerrarse.
nonisolated(unsafe) private weak var activeSession: CoreSession?
private let slot = OSAllocatedUnfairLock()

/// Las funciones que Kairo le da al núcleo, y el lugar de la sesión activa.
enum LibretroCallbacks {
    /// Toma el lugar de sesión activa, si está libre.
    static func claim(_ session: CoreSession) -> Bool {
        slot.withLockUnchecked {
            guard activeSession == nil else { return false }
            activeSession = session
            return true
        }
    }

    /// Libera el lugar, salvo que lo tenga otra sesión.
    static func release(_ session: CoreSession) {
        slot.withLockUnchecked {
            if activeSession == nil || activeSession === session {
                activeSession = nil
            }
        }
    }

    /// `retro_set_environment` y los cinco `retro_set_*` de imagen, sonido y controles.
    static func install(on library: LibretroCoreLibrary) {
        library.setEnvironment(kairoEnvironment)
        library.setVideoRefresh(kairoVideoRefresh)
        library.setAudioSample(kairoAudioSample)
        library.setAudioSampleBatch(kairoAudioSampleBatch)
        library.setInputPoll(kairoInputPoll)
        library.setInputState(kairoInputState)
    }
}

private func kairoEnvironment(_ command: UInt32, _ data: UnsafeMutableRawPointer?) -> Bool {
    activeSession?.environment.handle(command, data) ?? false
}

private func kairoVideoRefresh(_ data: UnsafeRawPointer?, _ width: UInt32, _ height: UInt32, _ pitch: Int) {
    activeSession?.receiveVideo(data, width: Int(width), height: Int(height), pitch: pitch)
}

private func kairoAudioSample(_ left: Int16, _ right: Int16) {
    activeSession?.receiveAudioSample(left: left, right: right)
}

private func kairoAudioSampleBatch(_ data: UnsafePointer<Int16>?, _ frames: Int) -> Int {
    if let data {
        activeSession?.receiveAudio(data, count: frames)
    }
    return frames
}

/// Los controles se leen en `kairoInputState`, que ve siempre el último estado.
private func kairoInputPoll() {}

private func kairoInputState(_ port: UInt32, _ device: UInt32, _ index: UInt32, _ id: UInt32) -> Int16 {
    guard let session = activeSession else { return 0 }
    return LibretroInput.state(mask: session.joypad.mask, port: port, device: device, index: index, id: id)
}
