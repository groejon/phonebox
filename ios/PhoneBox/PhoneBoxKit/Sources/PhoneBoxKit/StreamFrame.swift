/// PhoneBox sends UTF-8 SSE with LF or CRLF delimiters. Keep partial frames bounded.
public struct StreamFrame {
    private var line = [UInt8]()
    private var name = ""
    private var data = [String]()
    private var size = 0
    public enum Failure: Error { case invalidFrame }
    public init() {}
    public mutating func read(_ byte: UInt8) throws -> (String, String)? {
        size += 1
        guard size <= 4_194_304 else { throw Failure.invalidFrame }
        if byte != 10 { line.append(byte); return nil }
        if line.last == 13 { line.removeLast() }
        defer { line.removeAll(keepingCapacity: true) }
        if line.isEmpty {
            defer { name = ""; data.removeAll(); size = 0 }
            guard ["state","event","spectrum","work"].contains(name), !data.isEmpty else { return nil }
            return (name, data.joined(separator: "\n"))
        }
        let text = String(decoding: line, as: UTF8.self)
        let fields = text.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
        guard fields.count == 2 else { return nil }
        var value = fields[1]
        if value.first == " " { value = value.dropFirst() }
        if fields[0] == "event" { name = String(value) }
        if fields[0] == "data" { data.append(String(value)) }
        return nil
    }
}
