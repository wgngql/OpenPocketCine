import Foundation
import MonitorUI
import Observation
import OpenCineAppKit
import OpenCineAppKitApple
import OpenCineCore
import OpenCineDJIApple
import OpenPocketViewCore
import SwiftUI
import UIKit

enum SelfUseBuild {
    static var manualWiFi: Bool {
        let value = Bundle.main.object(forInfoDictionaryKey: "OPCSelfUseManualWiFi")
        return (value as? Bool) ?? (value as? String).map { ["yes", "true", "1"].contains($0.lowercased()) } ?? false
    }
}

@MainActor @Observable
final class SelfUseConnection {
    private(set) var request: ManualCameraWiFiJoin.Request?
    @ObservationIgnored private let joiner: ManualCameraWiFiJoin
    @ObservationIgnored private var pendingCancellation: (isCurrent: () -> Bool, cancel: () -> Void)?

    init(joiner: ManualCameraWiFiJoin? = nil) {
        let joiner = joiner ?? ManualCameraWiFiJoin()
        self.joiner = joiner
        joiner.onRequest = { [weak self] in self?.request = $0 }
    }

    func confirm(_ id: UUID) -> Bool {
        guard request?.id == id, pendingCancellation?.isCurrent() == true else { return false }
        return joiner.confirm(id: id, hasCameraAddress: DjiAppleWiFiJoiner.isCameraPathReady())
    }

    @discardableResult
    func cancel(_ id: UUID) -> Bool {
        guard request?.id == id else { return false }
        let action = pendingCancellation
        let current = action?.isCurrent() == true
        joiner.cancel(id: id)
        guard current else { return false }
        action?.cancel()
        return true
    }

    static var hotspotGuard: CameraHotspotHost {
        .init(withAttempt: { _, _ in throw ManualCameraWiFiJoin.Failure.unsupportedRoute },
            remove: { _, _ in }, currentSSID: { nil }, configuredSSIDs: { [] })
    }

    func adapt(
        _ original: DjiAppleConnectionTransport,
        camera: @escaping @MainActor () -> DjiAppleSighting?,
        host: DjiAppleTransportHost,
        rememberCredentials: @escaping @MainActor (String, String) -> Void = { _, _ in },
        cancelConnection: @escaping @MainActor () -> Void = {}
    ) -> DjiAppleConnectionTransport {
        var result = original
        result.network.joinAccessPoint = { [weak self] request in
            guard let self, request.isCurrent() else { throw CancellationError() }
            rememberCredentials(request.ssid, request.password)
            guard request.isCurrent() else { throw CancellationError() }
            self.pendingCancellation = (request.isCurrent, cancelConnection)
            try await self.joiner.join(ssid: request.ssid, password: request.password)
            try Task.checkCancellation()
            guard request.isCurrent(), let target = camera() else { throw CancellationError() }
            guard DjiAppleWiFiJoiner.isCameraPathReady() else { throw ManualCameraWiFiJoin.Failure.wrongCamera }
            try await Self.verifyCamera(target, ssid: request.ssid, host: host)
            try Task.checkCancellation()
            guard request.isCurrent() else { throw CancellationError() }
            host.journal("wifi: manual join identity verified")
        }
        result.network.rejectsCredentials = { _ in false }
        result.network.currentSSID = { nil }
        result.network.leave = { _ in }
        result.network.leaveIfCurrent = { _, _ in }
        result.network.joinHost = { _, _ in throw ManualCameraWiFiJoin.Failure.unsupportedRoute }
        return result
    }

    /// Existing identity-only handshake and a read-only query, without starting live video.
    private static func verifyCamera(
        _ target: DjiAppleSighting, ssid: String, host: DjiAppleTransportHost
    ) async throws {
        let probe = DjiAppleDatalink(
            port: UInt16(target.model.datalinkPort), tcpPoke: target.model.tcpPoke,
            pairingToken: target.model.pairingToken,
            subscriptionKeys: Commands.subscriptionKeys(for: target.model), host: host)
        defer { probe.onStatusFrame = nil; probe.close() }
        try await probe.open(identityOnly: true)
        let observed: String = try await DjiAppleWiFiJoiner.awaitCallback(timeout: .seconds(8)) { completion in
            probe.onStatusFrame = { frame in
                guard frame.cmdSet == 7, frame.cmdId == 7, Duml.isCommandReply(frame.flags) else { return }
                completion(.success(Duml.unpackStatusString(frame.payload)))
            }
            _ = probe.send(Commands.getWifiSsid(id: 0x7f00))
        }
        guard ManualCameraWiFiJoin.matchesIdentity(expectedSSID: ssid, observedSSID: observed) else {
            throw ManualCameraWiFiJoin.Failure.wrongCamera
        }
    }
}

struct ManualCameraWiFiSheet: View {
    let request: ManualCameraWiFiJoin.Request
    let confirm: () -> Bool
    let cancel: () -> Void
    @State private var revealPassword = false
    @State private var joined = false
    @State private var addressMissing = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Camera network") {
                    Text(verbatim: request.ssid).font(.body.monospaced()).textSelection(.enabled)
                    HStack {
                        Group {
                            if revealPassword { Text(verbatim: request.password) }
                            else { Text("Password hidden") }
                        }.font(.body.monospaced())
                        Spacer()
                        Button { revealPassword.toggle() } label: {
                            (revealPassword ? MonitorIcon.eyeOff : MonitorIcon.eye).frame(width: 22, height: 22)
                        }
                        .accessibilityLabel(Text(LocalizedStringKey(revealPassword ? "Hide password" : "Show password")))
                    }
                    Button {
                        UIPasteboard.general.setItems([["public.utf8-plain-text": request.password]],
                            options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(60)])
                    } label: {
                        HStack { MonitorIcon.copy.frame(width: 20, height: 20); Text("Copy password") }
                    }
                }
                Section {
                    Text("Open iPhone Settings > Wi-Fi. Join the camera network above, then return here. A camera network may have no internet.")
                    Toggle("I joined this network in Settings", isOn: $joined)
                    if addressMissing {
                        Text("No camera-network address yet. Finish joining in Settings, then try again.")
                            .foregroundStyle(.red)
                    }
                    Button("Continue") { addressMissing = !confirm() }
                        .disabled(!joined)
                }
            }
            .navigationTitle("Manual camera Wi-Fi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: cancel) } }
        }
        .interactiveDismissDisabled()
    }
}

struct LocalDiagnosticsSheet: View {
    @Environment(AppModel.self) private var model
    @State private var item: MonitorDiagnosticsShareItem?
    @State private var failure: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Local diagnostics") {
                    Text("This self-use build does not submit reports or images to the original developer.")
                    Button("Save diagnostic report") {
                        switch DiagnosticCenter.shared.beginShare(session: model.session) {
                        case .ready(let report): item = report
                        case .failed(let message): failure = message
                        }
                    }
                    if let failure { Text(LocalizedStringKey(failure)).foregroundStyle(.red) }
                }
            }
            .navigationTitle("Local diagnostics")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { model.isProblemReportPresented = false }
                }
            }
            .sheet(item: $item) { report in MonitorActivityShareSheet(items: [report.url]) }
        }
    }
}
