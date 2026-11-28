import KairoEmulation
import Testing
@testable import Kairo

@Test func rowsShowVersionsOrAFriendlyError() {
    let rows = AboutCoreRow.make { $0 == .nestopia ? .unavailable : .available(version: "1.0") }
    #expect(rows.map(\.name) == ["mGBA", "Nestopia UE", "bsnes"])
    #expect(rows.map(\.license) == ["MPL 2.0", "GPL 2.0", "GPL 3.0"])
    #expect(rows.map(\.status) == ["1.0", "No se pudo cargar", "1.0"])
}
