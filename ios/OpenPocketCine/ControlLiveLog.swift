import Foundation
import OpenCineAppKit
import OpenPocketViewCore

/// Structured expo lines for the agent loop: os.Logger + a capped Documents journal
/// (OpenCine's `DiagnosticJournal`). Pull with `tools/pull-control-log.sh` (no sudo, no pcap).
let ControlLiveLog = DiagnosticJournal(
    subsystem: "com.opencapture.openpocketcine", category: "session",
    file: prepareControlJournal(at: FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
        .appendingPathComponent("control-live.log")),
    redact: { PocketDiagnosticPrivacy.redact($0) })

/// Scrub older builds' raw packets before the journal opens a file handle or any export reads it.
/// A failed migration disables disk logging rather than exposing the untouched legacy file.
func prepareControlJournal(at url: URL?) -> URL? {
    guard let url else { return nil }
    guard FileManager.default.fileExists(atPath: url.path) else { return url }
    do {
        let existing = try String(contentsOf: url, encoding: .utf8)
        let safe = PocketDiagnosticPrivacy.redact(existing)
        if safe != existing { try safe.write(to: url, atomically: true, encoding: .utf8) }
        return url
    } catch {
        return nil
    }
}
