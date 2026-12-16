import XCTest
import PhoneBoxKit

final class StreamFrameTests: XCTestCase {
    func testFrames() throws {
        var parser = StreamFrame()
        let input = ": ping\n\nevent: close\ndata: fake\n\nevent: state\r\ndata: ä\r\ndata:b\r\n\r\nevent:event\ndata:{}\n\nevent: state\ndata: partial"
        let frames = try input.utf8.compactMap { try parser.read($0) }
        XCTAssertEqual(frames.map { $0.0 }, ["state", "event"])
        XCTAssertEqual(frames.map { $0.1 }, ["ä\nb", "{}"])
    }
    func testBound() throws {
        var parser = StreamFrame()
        for _ in 0..<4_194_304 { _ = try parser.read(65) }
        XCTAssertThrowsError(try parser.read(65))
    }
}
