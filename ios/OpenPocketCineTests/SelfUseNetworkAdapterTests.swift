import Foundation
import OpenCineCore
import OpenCineDJIApple
import OpenPocketViewCore
import XCTest
@testable import OpenPocketCine

@MainActor final class SelfUseNetworkAdapterTests: XCTestCase {
    func testManualCancellationNeverCallsTheAutomaticJoinOrRemovesNetworks() async throws {
        var nativeMutations = 0
        var cancellations = 0
        var current = true
        var retainedSSID: String?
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
        let transport = adapter.adapt(original, camera: { nil }, host: .init(),
            rememberCredentials: { ssid, _ in retainedSSID = ssid },
            cancelConnection: { cancellations += 1 })
        let task = Task {
            try await transport.network.joinAccessPoint(.init(ssid: "Osmo-Test", password: "synthetic-key",
                wpa3: false, otherSSIDs: [], persist: false, isCurrent: { current }))
        }
        let pending = await iterator.next() ?? nil
        let request = try XCTUnwrap(pending)
        XCTAssertEqual(adapter.request?.id, request.id)
        XCTAssertEqual(retainedSSID, "Osmo-Test")
        adapter.cancel(request.id)
        do { try await task.value; XCTFail("Cancelled join succeeded") }
        catch is CancellationError {}
        transport.network.leave("Osmo-Previous")
        transport.network.leaveIfCurrent("Osmo-Previous", { true })
        let systemSSID = await transport.network.currentSSID()
        XCTAssertNil(systemSSID)
        XCTAssertNil(adapter.request)
        XCTAssertEqual(nativeMutations, 0)
        XCTAssertEqual(cancellations, 1)
        adapter.cancel(request.id)
        XCTAssertEqual(cancellations, 1)
        XCTAssertFalse(transport.network.rejectsCredentials(CancellationError()))
        let cleared = await iterator.next() ?? nil
        XCTAssertNil(cleared)
        let retiredTask = Task {
            try await transport.network.joinAccessPoint(.init(ssid: "Osmo-Test", password: "synthetic-key",
                wpa3: false, otherSSIDs: [], persist: false, isCurrent: { current }))
        }
        let next = await iterator.next() ?? nil
        let retiredRequest = try XCTUnwrap(next)
        current = false
        XCTAssertFalse(adapter.confirm(retiredRequest.id))
        XCTAssertFalse(adapter.cancel(retiredRequest.id))
        do { try await retiredTask.value; XCTFail("Retired join succeeded") }
        catch is CancellationError {}
        XCTAssertEqual(cancellations, 1, "Old sheets must not cancel a replacement connection")
        XCTAssertEqual(nativeMutations, 0)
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

    func testManualTimeoutDoesNotBecomeBluetoothGuidance() {
        let session = CameraSession()
        session.lastConnectError = ManualCameraWiFiJoin.Failure.timedOut
        let failure = session.typedFailure(ManualCameraWiFiJoin.Failure.timedOut.localizedDescription)
        XCTAssertTrue(failure.message.contains("Manual Wi-Fi"))
        XCTAssertFalse(failure.message.contains("Bluetooth"))
        XCTAssertTrue(failure.code.contains("wifi.manual-timeout"))
    }

    func testLegacyJournalIsScrubbedBeforeReadersOpenIt() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("control-live.log")
        let old = "control: ack 0x07/0x0E seq=3 payload=00 03 41 42 43 decision=match reply=true\n"
        try old.write(to: file, atomically: true, encoding: .utf8)
        XCTAssertEqual(prepareControlJournal(at: file), file)
        let safe = try String(contentsOf: file, encoding: .utf8)
        XCTAssertFalse(safe.contains("41 42 43"))
        XCTAssertTrue(safe.contains("decision=match"))
        XCTAssertEqual(prepareControlJournal(at: file), file)
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), safe)
    }

    func testUnreadableLegacyJournalFailsClosed() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        try Data([0xff, 0xfe, 0xfd]).write(to: file)
        XCTAssertNil(prepareControlJournal(at: file))
        XCTAssertEqual(try Data(contentsOf: file), Data([0xff, 0xfe, 0xfd]))
    }
}
