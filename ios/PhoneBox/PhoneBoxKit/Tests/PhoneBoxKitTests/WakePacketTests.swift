import XCTest
import PhoneBoxKit

final class WakePacketTests: XCTestCase {
    func testMagicPacket() throws {
        let packet = try XCTUnwrap(WakePacket.make("02-AA-bb-03-04-05"))
        XCTAssertEqual(packet.count, 102)
        XCTAssertEqual(Array(packet.prefix(6)), Array(repeating: 255, count: 6))
        XCTAssertEqual(Array(packet.suffix(6)), [2,170,187,3,4,5])
        for bad in ["", "ff:ff:ff:ff:ff:ff", "00:00:00:00:00:00", "02:1:22:33:44:55"] {
            XCTAssertNil(WakePacket.make(bad))
        }
    }
}
