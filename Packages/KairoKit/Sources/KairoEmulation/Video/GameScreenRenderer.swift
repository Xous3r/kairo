import CoreGraphics
import Metal
import MetalKit

/// Dibuja el último cuadro del buzón con Metal: fondo negro y la imagen tan grande como quepa
/// en la pantalla, con "bilineal nítido": cada píxel del juego queda parejo y solo su borde se
/// suaviza un píxel de pantalla. Vive en el hilo principal, como la vista que lo usa.
@MainActor
public final class GameScreenRenderer: NSObject, MTKViewDelegate {
    /// Ancho sobre alto de la imagen, el que informa el núcleo (`GameAVInfo.aspectRatio`).
    public var aspectRatio: Double = 1.5

    private let device: MTLDevice
    private let mailbox: FrameMailbox
    private let queue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState
    private let sampler: MTLSamplerState
    private var texture: MTLTexture?
    private var uploadedSequence: UInt64 = 0

    /// `nil` si el shader no compila o falta algo de Metal.
    public init?(device: MTLDevice, mailbox: FrameMailbox) {
        guard let library = try? device.makeLibrary(source: Self.shaderSource, options: nil),
            let vertex = library.makeFunction(name: "kairo_screen_vertex"),
            let fragment = library.makeFunction(name: "kairo_screen_fragment"),
            let queue = device.makeCommandQueue()
        else { return nil }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertex
        descriptor.fragmentFunction = fragment
        descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        let samplerDescriptor = MTLSamplerDescriptor()
        // Lineal: el fragmento corre la coordenada para que solo mezcle en el borde de cada píxel.
        samplerDescriptor.minFilter = .linear
        samplerDescriptor.magFilter = .linear
        samplerDescriptor.sAddressMode = .clampToEdge
        samplerDescriptor.tAddressMode = .clampToEdge
        guard let pipeline = try? device.makeRenderPipelineState(descriptor: descriptor),
            let sampler = device.makeSamplerState(descriptor: samplerDescriptor)
        else { return nil }
        self.device = device
        self.mailbox = mailbox
        self.queue = queue
        self.pipeline = pipeline
        self.sampler = sampler
        super.init()
    }

    /// Limpia `target` en negro y dibuja encima el último cuadro, si hay.
    public func encode(into target: MTLTexture, commandBuffer: MTLCommandBuffer) {
        uploadLatestFrame()
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = target
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        pass.colorAttachments[0].storeAction = .store
        guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: pass) else { return }
        defer { encoder.endEncoding() }
        guard let texture else { return }
        let rect = ScreenLayout.aspectFit(aspectRatio: aspectRatio, in: CGSize(width: target.width, height: target.height))
        guard rect.width >= 1, rect.height >= 1 else { return }
        // Píxeles de pantalla por píxel del juego, a lo ancho y a lo alto.
        var scale = SIMD2<Float>(Float(rect.width) / Float(texture.width), Float(rect.height) / Float(texture.height))
        encoder.setViewport(
            MTLViewport(
                originX: rect.minX, originY: rect.minY, width: rect.width, height: rect.height, znear: 0, zfar: 1))
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentTexture(texture, index: 0)
        encoder.setFragmentSamplerState(sampler, index: 0)
        encoder.setFragmentBytes(&scale, length: MemoryLayout<SIMD2<Float>>.stride, index: 0)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
    }

    public func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    public func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable, let commandBuffer = queue.makeCommandBuffer() else { return }
        encode(into: drawable.texture, commandBuffer: commandBuffer)
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }

    /// Sube el cuadro más nuevo a la textura, solo si cambió desde la última vez.
    private func uploadLatestFrame() {
        mailbox.withLatestFrame { frame in
            guard frame.sequence != uploadedSequence, let base = frame.pixels.baseAddress else { return }
            if texture?.width != frame.width || texture?.height != frame.height {
                let descriptor = MTLTextureDescriptor.texture2DDescriptor(
                    pixelFormat: .bgra8Unorm, width: frame.width, height: frame.height, mipmapped: false)
                descriptor.usage = .shaderRead
                texture = device.makeTexture(descriptor: descriptor)
            }
            texture?.replace(
                region: MTLRegionMake2D(0, 0, frame.width, frame.height), mipmapLevel: 0, withBytes: base,
                bytesPerRow: frame.bytesPerRow)
            uploadedSequence = frame.sequence
        }
    }

    /// Un rectángulo que llena el viewport. El fragmento hace "bilineal nítido": dentro de cada
    /// píxel del juego muestrea su centro, y solo en la franja del borde (medio píxel de pantalla
    /// de cada lado) corre la coordenada para que el filtro lineal mezcle con el vecino. El alfa
    /// del cuadro no se usa: el fragmento devuelve 1.
    private static let shaderSource = """
        #include <metal_stdlib>
        using namespace metal;

        struct ScreenVaryings {
            float4 position [[position]];
            float2 uv;
        };

        vertex ScreenVaryings kairo_screen_vertex(uint id [[vertex_id]]) {
            float2 uv = float2(float(id & 1), float(id >> 1));
            ScreenVaryings out;
            out.position = float4(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0, 0.0, 1.0);
            out.uv = uv;
            return out;
        }

        fragment float4 kairo_screen_fragment(ScreenVaryings in [[stage_in]],
                                              texture2d<float> frame [[texture(0)]],
                                              sampler linearSampler [[sampler(0)]],
                                              constant float2 &pixelScale [[buffer(0)]]) {
            float2 size = float2(frame.get_width(), frame.get_height());
            float2 scale = max(pixelScale, float2(1.0));
            float2 texel = in.uv * size;
            float2 base = floor(texel);
            float2 fromCenter = texel - base - 0.5;
            float2 plateau = 0.5 - 0.5 / scale;
            float2 shifted = (fromCenter - clamp(fromCenter, -plateau, plateau)) * scale + 0.5;
            return float4(frame.sample(linearSampler, (base + shifted) / size).rgb, 1.0);
        }
        """
}
