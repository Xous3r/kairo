import KairoEmulation
import SwiftUI
import UniformTypeIdentifiers

/// La pantalla de cada pestaña con la barra inferior de Kairo, y el juego abierto encima.
struct RootView: View {
    @Environment(\.skin) private var skin
    @State private var selection: KairoTab = .inicio
    @State private var choosingGame = false
    @State private var session: GameSessionModel?
    @State private var openError: GameOpenError?

    var body: some View {
        Group {
            switch selection {
            case .inicio: InicioView(onOpenGame: { choosingGame = true })
            case .coleccion: ColeccionView()
            case .skins: SkinsView()
            case .ajustes: AjustesView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(skin.color(.bg).ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            KairoTabBar(selection: $selection)
        }
        .fileImporter(isPresented: $choosingGame, allowedContentTypes: [Self.gbaType]) { result in
            guard case .success(let url) = result else { return }
            open(url)
        }
        .alert(
            "No se pudo abrir", isPresented: Binding(get: { openError != nil }, set: { if !$0 { openError = nil } }),
            presenting: openError
        ) { _ in
            Button("Entendido", role: .cancel) {}
        } message: { error in
            Text(error.message)
        }
        .fullScreenCover(item: $session) { model in
            GameView(model: model) { session = nil }
        }
        .onAppear(perform: openTestGameIfAsked)
    }

    /// Los juegos de GBA, con el tipo que declara Kairo.
    private static let gbaType = UTType(filenameExtension: "gba", conformingTo: .data) ?? .data

    private func open(_ url: URL) {
        switch GameOpener.open(url) {
        case .success(let game): session = GameSessionModel(game: game)
        case .failure(let error): openError = error
        }
    }

    /// Solo en Debug: las pruebas de interfaz pasan una ROM en base64 y la app la abre al
    /// aparecer, como si se hubiera elegido en Archivos.
    private func openTestGameIfAsked() {
        #if DEBUG
        guard session == nil,
            let base64 = ProcessInfo.processInfo.environment["KAIRO_JUEGO_DE_PRUEBA"],
            let data = Data(base64Encoded: base64)
        else { return }
        // Cada prueba empieza sin guardado rápido: sus estados van a una carpeta nueva.
        let states = FileManager.default.temporaryDirectory
            .appendingPathComponent("KairoPrueba-\(UUID().uuidString)", isDirectory: true)
        session = GameSessionModel(game: GameFile(name: "Prueba.gba", data: data), statesRoot: states)
        #endif
    }
}
