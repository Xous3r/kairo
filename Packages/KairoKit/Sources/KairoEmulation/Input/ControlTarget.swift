/// Lo que puede apretar un dedo en la pantalla de juego: un botón del control o el menú.
public enum ControlTarget: Hashable, Sendable {
    case button(JoypadButton)
    case menu
}
