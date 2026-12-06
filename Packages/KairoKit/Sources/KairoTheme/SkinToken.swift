/// Los 16 colores de una skin, con los nombres de las variables CSS del lienzo.
public enum SkinToken: String, CaseIterable, Sendable {
    /// Fondo.
    case bg
    /// Botón A y acciones.
    case a
    /// Sombra de A.
    case ad
    /// A que se lee sobre las tarjetas.
    case ai
    /// Texto sobre A.
    case aon
    /// A clara (nubes).
    case al
    /// Botón B y lo que está activo.
    case b
    /// Sombra de B.
    case bd
    /// Tarjetas.
    case s
    /// Sombra de las tarjetas.
    case sd
    /// Línea suave.
    case ln
    /// Borde visible.
    case lo
    /// Texto.
    case t
    /// Texto secundario.
    case m
    /// Carcasa transparente de la pantalla de juego (su tinte).
    case sh
    /// Fondo de la carcasa, lo que se ve a través del plástico.
    case shd
}
