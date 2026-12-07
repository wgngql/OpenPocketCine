import Foundation
import OpenCineCore

/// Operator admission only; the shell still verifies the camera over its network.
@MainActor
public final class ManualCameraWiFiJoin {
    public struct Request: Identifiable, Equatable, Sendable {
        public let id: UUID
        public let ssid: String
        public let password: String
    }

    public enum Failure: Error, LocalizedError {
        case timedOut
        case wrongCamera
        case unsupportedRoute

        nonisolated public var errorDescription: String? {
            switch self {
            case .timedOut: "Manual Wi-Fi joining timed out. Connect again when you are ready."
            case .wrongCamera: "The network did not identify the selected camera. Check the network in Settings."
            case .unsupportedRoute: "This self-use build supports the camera's own Wi-Fi only."
            }
        }
    }

    public private(set) var request: Request?
    public var onRequest: (Request?) -> Void = { _ in }
    private let clock: HostClock
    private var continuation: CheckedContinuation<Void, Error>?
    private var deadline: Task<Void, Never>?

    public init(clock: HostClock = .live) { self.clock = clock }

    public func join(ssid: String, password: String) async throws {
        try Task.checkCancellation()
        if let old = request { cancel(id: old.id) }
        let next = Request(id: UUID(), ssid: ssid, password: password)
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (waiting: CheckedContinuation<Void, Error>) in
                guard !Task.isCancelled else {
                    waiting.resume(throwing: CancellationError())
                    return
                }
                continuation = waiting
                request = next
                deadline = Task { [weak self, clock] in
                    do { try await clock.sleep(.seconds(120)) }
                    catch { return }
                    self?.finish(id: next.id, error: Failure.timedOut)
                }
                onRequest(next)
            }
        } onCancel: {
            Task { @MainActor [weak self] in self?.cancel(id: next.id) }
        }
        try Task.checkCancellation()
    }

    @discardableResult
    public func confirm(id: UUID, hasCameraAddress: Bool) -> Bool {
        guard request?.id == id, hasCameraAddress else { return false }
        finish(id: id, error: nil)
        return true
    }

    public func cancel(id: UUID) { finish(id: id, error: CancellationError()) }

    nonisolated public static func matchesIdentity(expectedSSID: String, observedSSID: String) -> Bool {
        !expectedSSID.isEmpty && expectedSSID == observedSSID
    }

    private func finish(id: UUID, error: Error?) {
        guard request?.id == id, let waiting = continuation else { return }
        request = nil
        continuation = nil
        deadline?.cancel()
        deadline = nil
        onRequest(nil)
        if let error { waiting.resume(throwing: error) }
        else { waiting.resume() }
    }
}
