import Testing
@testable import Kairo

@Test(arguments: zip(
    [0, 4, 5, 11, 12, 19, 20, 23],
    ["Buenas noches", "Buenas noches", "Buenos días", "Buenos días",
     "Buenas tardes", "Buenas tardes", "Buenas noches", "Buenas noches"]
))
func greetingByHour(_ hour: Int, _ expected: String) {
    #expect(Greeting.text(forHour: hour) == expected)
}
