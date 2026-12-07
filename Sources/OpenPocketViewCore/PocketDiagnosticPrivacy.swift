import Foundation

/// App diagnostics keep command metadata, never packet bodies that may contain Wi-Fi credentials.
public enum PocketDiagnosticPrivacy {
    public static func redact(_ text: String) -> String {
        var safe = DJICameraNetwork.redact(text)
        let lower = safe.lowercased()
        if lower.contains("payload") || lower.contains("hex") || lower.contains("raw") {
            safe = mask(safe, using: payloadFields)
        }
        if lower.contains("gatt") {
            safe = mask(safe, using: gattValues)
        }
        return safe
    }

    // Values end at the next structured field or line, not at a space between bytes.
    // Explicit line boundaries also cover timestamped rows inside historical full reports.
    private static let payloadFields = try! NSRegularExpression(
        pattern: #"(?i)(\b(?:payload|hex|raw)[ \t]*[:=])[^\r\n]*?(?=[ \t]+[a-z_][a-z0-9_.-]*[ \t]*=|[\r\n]|$)"#)
    private static let gattValues = try! NSRegularExpression(
        pattern: #"(?i)(\bble:[ \t]*gatt[ \t]+val[ \t]+[^ \t\r\n]+(?:[ \t]+\d+B)?[ \t]+)[^\r\n]*?(?=[ \t]+[a-z_][a-z0-9_.-]*[ \t]*=|[\r\n]|$)"#)

    private static func mask(_ text: String, using expression: NSRegularExpression) -> String {
        expression.stringByReplacingMatches(
            in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "$1<redacted>")
    }
}
