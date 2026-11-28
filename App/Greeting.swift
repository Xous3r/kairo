/// El saludo de Inicio según la hora del día.
enum Greeting {
    /// De 5 a 11, "Buenos días"; de 12 a 19, "Buenas tardes"; de 20 a 4, "Buenas noches".
    static func text(forHour hour: Int) -> String {
        switch hour {
        case 5...11: "Buenos días"
        case 12...19: "Buenas tardes"
        default: "Buenas noches"
        }
    }
}
