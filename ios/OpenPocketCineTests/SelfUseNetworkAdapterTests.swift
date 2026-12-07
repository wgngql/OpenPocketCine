import Foundation
import OpenCineCore
import OpenCineDJIApple
import OpenPocketViewCore
import XCTest
@testable import OpenPocketCine

@MainActor final class SelfUseNetworkAdapterTests: XCTestCase {
    func testManualCancellationNeverCallsTheAutomaticJoinOrRemovesNetworks() async throws {
        var nativeMutations = 0
        let original = DjiAppleConnectionTransport(
            bluetooth: .init(connect: { _ in }, frames: { AsyncStream { $0.finish() } },
                send: { _ in }, disconnectAndWait: {}, retryableDrop: { _ in false }),
            network: .init(cameraPathReady: { false }, stationPathReady: { _ in false },
                joinAccessPoint: { _ in nativeMutations += 1 }, rejectsCredentials: { _ in true },
                joinHost: { _, _ in nativeMutations += 1; return nil },
                leave: { _ in nativeMutations += 1 }, currentSSID: { "Osmo-Previous" },
                candidates: { _ in [] }, subnetSize: { _ in nil }),
            makeEndpoint: { _, _, _ in fatalError("No endpoint should be created") },
            localNetworkDenied: { _ in false })
        let joiner = ManualCameraWiFiJoin()
        let adapter = SelfUseConnection(joiner: joiner)
        let (events, sink) = AsyncStream<ManualCameraWiFiJoin.Request?>.makeStream()
        let publication = joiner.onRequest
        joiner.onRequest = { publication($0); sink.yield($0) }
        var iterator = events.makeAsyncIterator()
        let transport = adapter.adapt(original, camera: { nil }, host: .init())
        let task = Task {
            try await transport.network.joinAccessPoint(.init(ssid: "Osmo-Test", password: "synthetic-key",
                wpa3: false, otherSSIDs: [], persist: false))
        }
        let pending = await iterator.next() ?? nil
        let request = try XCTUnwrap(pending)
        XCTAssertEqual(adapter.request?.id, request.id)
        adapter.cancel(request.id)
        do { try await task.value; XCTFail("Cancelled join succeeded") }
        catch is CancellationError {}
        transport.network.leave("Osmo-Previous")
        transport.network.leaveIfCurrent("Osmo-Previous", { true })
        let systemSSID = await transport.network.currentSSID()
        XCTAssertNil(systemSSID)
        XCTAssertNil(adapter.request)
        XCTAssertEqual(nativeMutations, 0)
        XCTAssertFalse(transport.network.rejectsCredentials(CancellationError()))
    }

    func testRetiredAttemptDoesNotRequestManualJoin() async throws {
        let original = DjiAppleConnectionTransport(bluetooth: .init(connect: { _ in },
            frames: { AsyncStream { $0.finish() } }, send: { _ in }, disconnectAndWait: {},
            retryableDrop: { _ in false }), network: .init(cameraPathReady: { false },
                stationPathReady: { _ in false }, joinAccessPoint: { _ in XCTFail("Automatic join called") },
                rejectsCredentials: { _ in true }, joinHost: { _, _ in nil }, leave: { _ in },
                currentSSID: { nil }, candidates: { _ in [] }, subnetSize: { _ in nil }),
            makeEndpoint: { _, _, _ in fatalError("No endpoint should be created") },
            localNetworkDenied: { _ in false })
        let adapter = SelfUseConnection()
        let transport = adapter.adapt(original, camera: { nil }, host: .init())
        do {
            try await transport.network.joinAccessPoint(.init(ssid: "Osmo-Test", password: "synthetic-key",
                wpa3: false, otherSSIDs: [], persist: false, isCurrent: { false }))
            XCTFail("Retired join succeeded")
        } catch is CancellationError {}
        XCTAssertNil(adapter.request)
    }
}
