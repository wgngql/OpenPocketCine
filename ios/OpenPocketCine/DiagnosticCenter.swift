import Foundation
import class OpenCineCore.LocalVPNNotice
import OpenCineAppKit
import OpenCineAppKitApple
import OpenCineCameraControls
import OpenPocketViewCore
import UIKit

/// This app's on-device diagnostics: OpenCine's `DiagnosticCenterRuntime` with this app's
/// journal, redaction, incidents and Local Network status, read through its session.
final class DiagnosticCenter: DiagnosticCenterRuntime {
    static let shared = DiagnosticCenter()

    private init() {
        super.init(
            host: .init(
                product: "OpenPocketCine", subsystem: "com.opencapture.openpocketcine",
                journal: ControlLiveLog, redact: { PocketDiagnosticPrivacy.redact($0) },
                isSafeNetwork: { DJICameraNetwork.isAccessPoint($0) }, incidents: { AppDiagnostics.incidents },
                localNetwork: { LocalNetworkAccess.status.rawValue },
                currentCamera: { Self.camera(AppModelDiagnosticsAnchor.session) }))
    }

    @MainActor static func camera(_ session: CameraSession) -> DiagnosticCamera {
        DiagnosticCamera(
            family: session.connectedCamera?.model.family, model: session.connectedCamera?.model.name,
            phase: session.phase)
    }

    @MainActor
    func manualReport(session: CameraSession) -> String {
        PocketDiagnosticPrivacy.redact(manualReport(camera: Self.camera(session)))
    }

    @MainActor
    func writeReport(session: CameraSession) -> URL? {
        if case .written(let url) = writeReportFile(session: session) { return url }
        return nil
    }

    @MainActor
    func writeReportFile(session: CameraSession) -> ReportWrite {
        // Do not call the base writer: it would persist historical packet bodies before redaction.
        let body = PocketDiagnosticPrivacy.redact(
            DiagnosticReport.fullReport(
                environment: environment(camera: Self.camera(session)),
                journal: host.journal.recentLines(),
                exceptions: Self.readLines(Self.exceptionsURL),
                extras: Self.metricKitExtras() + host.incidents().reportExtras(),
                isSafeNetwork: host.isSafeNetwork))
        guard let dir = Self.diagnosticsDirectory else {
            return .failed("No diagnostics storage is available on this iPhone.")
        }
        let url = dir.appendingPathComponent("report.txt")
        do {
            try body.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            return .failed("The report could not be written: \(PocketDiagnosticPrivacy.redact(error.localizedDescription))")
        }
        event(
            level: .notice, category: .diagnostics, code: "report",
            message: "wrote diagnostic report")
        return .written(url)
    }

    /// Compact paste plus `report.txt` for the system share sheet.
    @MainActor
    func beginShare(session: CameraSession) -> ShareOutcome {
        // Sanitize before the compact formatter truncates a historical journal line.
        let compact = DiagnosticReport.compactSummary(
            environment: environment(camera: Self.camera(session)),
            recent: host.journal.recentLines().map { PocketDiagnosticPrivacy.redact($0) },
            isSafeNetwork: host.isSafeNetwork)
        UIPasteboard.general.string = PocketDiagnosticPrivacy.redact(compact)
        event(
            level: .notice, category: .diagnostics, code: "testflight-paste",
            message: "copied compact diagnostics for TestFlight feedback")
        onCopiedForTestFlight?()
        switch writeReportFile(session: session) {
        case .written(let url): return .ready(MonitorDiagnosticsShareItem(url: url))
        case .failed(let message): return .failed(message)
        }
    }
}

/// Weak back-reference so screenshot handling can read the live session
/// without a DiagnosticCenter ↔ AppModel import cycle at init.
enum AppModelDiagnosticsAnchor {
    @MainActor static weak var model: AppModel?
    @MainActor static var session: CameraSession {
        model?.session ?? CameraSession()
    }
}

extension LocalVPNNotice {
    /// This app's once-per-launch local VPN line in the diagnostics journal.
    static let app = LocalVPNNotice { message in
        DiagnosticCenter.shared.event(
            level: .notice, category: .session, code: "vpn", message: message)
    }
}
