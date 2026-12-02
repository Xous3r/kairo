import LibretroC

/// Cómo llegan los píxeles de un núcleo.
public enum PixelFormat: Sendable, Equatable {
    /// 16 bits por píxel: 5 de rojo, 6 de verde y 5 de azul.
    case rgb565
    /// 32 bits por píxel; el byte alto no se usa.
    case xrgb8888
}

/// El tamaño de la imagen y los tiempos de un juego, como los informa el núcleo.
public struct GameAVInfo: Equatable, Sendable {
    public var baseWidth: Int
    public var baseHeight: Int
    public var maxWidth: Int
    public var maxHeight: Int
    /// Ancho sobre alto de la imagen como se muestra, que puede no ser el de los píxeles.
    public var aspectRatio: Double
    /// Cuadros de video por segundo.
    public var fps: Double
    /// Cuadros de audio (izquierdo y derecho) por segundo.
    public var sampleRate: Double

    /// Si `aspectRatio` es 0 o menos, vale `baseWidth / baseHeight`, como dice libretro.
    public init(
        baseWidth: Int, baseHeight: Int, maxWidth: Int, maxHeight: Int,
        aspectRatio: Double, fps: Double, sampleRate: Double
    ) {
        self.baseWidth = baseWidth
        self.baseHeight = baseHeight
        self.maxWidth = maxWidth
        self.maxHeight = maxHeight
        self.aspectRatio = Self.aspect(aspectRatio, width: baseWidth, height: baseHeight)
        self.fps = fps
        self.sampleRate = sampleRate
    }

    init(_ info: retro_system_av_info) {
        self.init(
            baseWidth: Int(info.geometry.base_width), baseHeight: Int(info.geometry.base_height),
            maxWidth: Int(info.geometry.max_width), maxHeight: Int(info.geometry.max_height),
            aspectRatio: Double(info.geometry.aspect_ratio),
            fps: info.timing.fps, sampleRate: info.timing.sample_rate)
    }

    /// `SET_GEOMETRY`: cambia el tamaño y la proporción; los tiempos quedan.
    mutating func apply(_ geometry: retro_game_geometry) {
        baseWidth = Int(geometry.base_width)
        baseHeight = Int(geometry.base_height)
        maxWidth = Int(geometry.max_width)
        maxHeight = Int(geometry.max_height)
        aspectRatio = Self.aspect(Double(geometry.aspect_ratio), width: baseWidth, height: baseHeight)
    }

    private static func aspect(_ ratio: Double, width: Int, height: Int) -> Double {
        if ratio > 0 { return ratio }
        return height > 0 ? Double(width) / Double(height) : 1
    }
}
