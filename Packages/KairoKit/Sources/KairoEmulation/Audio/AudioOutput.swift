import AVFoundation
import os

/// Lo que puede fallar al arrancar el sonido.
public enum AudioOutputError: Error, Equatable {
    /// El sistema no tiene ahora una salida de audio con una frecuencia válida.
    case noOutput
}

/// Lleva el sonido del juego a la salida del sistema: un `AVAudioSourceNode` estéreo de
/// `Float32` le pide cada bloque al `AudioResampler`. Si la salida cambia (audífonos,
/// Bluetooth), vuelve a conectar con la frecuencia nueva y sigue sonando.
public final class AudioOutput: @unchecked Sendable {
    private static let log = Logger(subsystem: "app.kairo", category: "audio")

    private let resampler: AudioResampler
    /// El motor y lo que sigue se tocan solo en esta cola.
    private let queue = DispatchQueue(label: "app.kairo.audio-output")
    private let engine = AVAudioEngine()
    private var source: AVAudioSourceNode?
    /// La frecuencia con que está conectada la fuente; 0 si hay que volver a conectarla.
    private var connectedRate = 0.0
    private var wantsToPlay = false
    private var stopped = false
    private var restarts = 0
    private var observer: (any NSObjectProtocol)?

    public init(resampler: AudioResampler) {
        self.resampler = resampler
        // De cualquier motor: el sistema avisa así cuando cambia la salida.
        observer = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: nil, queue: nil
        ) { [weak self] _ in
            self?.configurationChanged()
        }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
        engine.stop()
    }

    /// Cuántas veces volvió a conectar porque cambió la salida.
    public var restartCount: Int {
        queue.sync { restarts }
    }

    /// Conecta la fuente con la frecuencia de la salida y arranca. Si ya suena, no hace nada.
    public func start() throws {
        try queue.sync {
            guard !stopped else { return }
            wantsToPlay = true
            guard !engine.isRunning else { return }
            try connectAndStart()
        }
    }

    /// Calla la salida sin soltarla.
    public func pause() {
        queue.sync {
            wantsToPlay = false
            engine.pause()
        }
    }

    /// Suelta la salida. Después no vuelve a sonar.
    public func stop() {
        queue.sync {
            stopped = true
            wantsToPlay = false
            engine.stop()
        }
    }

    /// En la cola. Antes de tocar el mezclador revisa la salida: conectar con un formato sin
    /// frecuencia cierra la app con una excepción de Objective-C.
    private func connectAndStart() throws {
        let output = engine.outputNode.outputFormat(forBus: 0)
        guard output.sampleRate > 0, output.channelCount > 0,
            let format = AVAudioFormat(standardFormatWithSampleRate: output.sampleRate, channels: 2)
        else { throw AudioOutputError.noOutput }
        let node: AVAudioSourceNode
        if let source {
            node = source
        } else {
            node = Self.makeSource(resampler)
            engine.attach(node)
            source = node
        }
        if connectedRate != output.sampleRate {
            engine.disconnectNodeOutput(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            connectedRate = output.sampleRate
        }
        resampler.setOutputRate(output.sampleRate)
        engine.prepare()
        try engine.start()
    }

    /// El sistema detuvo el motor porque cambió la salida: hay que volver a conectar.
    private func configurationChanged() {
        queue.async { [weak self] in
            guard let self, !stopped else { return }
            restarts += 1
            connectedRate = 0
            guard wantsToPlay else { return }
            do {
                try connectAndStart()
            } catch {
                Self.log.error("No se pudo volver a conectar el sonido: \(String(describing: error), privacy: .public)")
            }
        }
    }

    /// Hilo de audio: cada bloque sale del remuestreador, un búfer por canal.
    private static func makeSource(_ resampler: AudioResampler) -> AVAudioSourceNode {
        AVAudioSourceNode { _, _, frameCount, audioBufferList in
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard buffers.count >= 2,
                let left = buffers[0].mData?.assumingMemoryBound(to: Float.self),
                let right = buffers[1].mData?.assumingMemoryBound(to: Float.self)
            else { return noErr }
            resampler.render(left: left, right: right, frames: Int(frameCount))
            return noErr
        }
    }
}
