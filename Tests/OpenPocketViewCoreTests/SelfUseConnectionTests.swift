import Foundation
import OpenCineCore
import OpenCineCoreTestSupport
import Testing
@testable import OpenPocketViewCore

@Suite struct SelfUseConnectionTests {
    @Test @MainActor func manualJoinRequiresExplicitConfirmationAndCameraAddress() async throws {
        let owner = ManualCameraWiFiJoin()
        let (events, sink) = AsyncStream<ManualCameraWiFiJoin.Request?>.makeStream()
        owner.onRequest = { sink.yield($0) }
        var iterator = events.makeAsyncIterator()
        let task = Task { try await owner.join(ssid: "Osmo-Test", password: "synthetic-key") }
        let request = try #require(await iterator.next() ?? nil)
        #expect(request.ssid == "Osmo-Test")
        #expect(!owner.confirm(id: request.id, hasCameraAddress: false))
        #expect(owner.request?.id == request.id)
        #expect(owner.confirm(id: request.id, hasCameraAddress: true))
        try await task.value
        #expect(owner.request == nil)
    }

    @Test @MainActor func cancelledRequestCannotApproveItsReplacement() async throws {
        let owner = ManualCameraWiFiJoin()
        let (events, sink) = AsyncStream<ManualCameraWiFiJoin.Request?>.makeStream()
        owner.onRequest = { sink.yield($0) }
        var iterator = events.makeAsyncIterator()
        let first = Task { try await owner.join(ssid: "Osmo-First", password: "synthetic-one") }
        let old = try #require(await iterator.next() ?? nil)
        owner.cancel(id: old.id)
        do { try await first.value; Issue.record("Cancelled join succeeded") }
        catch is CancellationError {}
        _ = await iterator.next()
        let second = Task { try await owner.join(ssid: "Osmo-Second", password: "synthetic-two") }
        let next = try #require(await iterator.next() ?? nil)
        #expect(!owner.confirm(id: old.id, hasCameraAddress: true))
        #expect(owner.request?.id == next.id)
        #expect(owner.confirm(id: next.id, hasCameraAddress: true))
        try await second.value
    }

    @Test @MainActor func cancelledTaskRetiresPendingManualRequest() async throws {
        let owner = ManualCameraWiFiJoin()
        let (events, sink) = AsyncStream<ManualCameraWiFiJoin.Request?>.makeStream()
        owner.onRequest = { sink.yield($0) }
        var iterator = events.makeAsyncIterator()
        let task = Task { try await owner.join(ssid: "Osmo-Test", password: "synthetic-key") }
        _ = try #require(await iterator.next() ?? nil)
        task.cancel()
        do { try await task.value; Issue.record("Cancelled task succeeded") }
        catch is CancellationError {}
        #expect(owner.request == nil)
    }

    @Test func packetSecretsAreRemovedFromNewAndHistoricalDiagnosticLines() {
        let payload = "00 09 54 65 73 74 4B 65 79 34 32"
        for prefix in ["", "2026-01-01T00:00:00Z "] {
            let input = prefix + "control: ack 0x07/0x0e seq=7 flags=0xc0 payload=" + payload
                + " decision=match reply=true"
            let safe = PocketDiagnosticPrivacy.redact(input)
            #expect(!safe.contains(payload))
            #expect(safe.contains("0x07/0x0e"))
            #expect(safe.contains("decision=match reply=true"))
            #expect(safe.contains("<redacted>"))
        }
        #expect(!PocketDiagnosticPrivacy.redact("ble: gatt val FFF5 54 65 73 74").contains("54 65 73 74"))
        #expect(!PocketDiagnosticPrivacy.redact("password=synthetic-key").contains("synthetic-key"))
        #expect(PocketDiagnosticPrivacy.redact("wifi: join refused error.connection.wifi-join.code8")
            .contains("code8"))
    }

    @Test @MainActor func manualJoinTimesOutWithoutAdmittingTheNetwork() async throws {
        let clock = ManualHostClock()
        let owner = ManualCameraWiFiJoin(clock: clock.clock)
        let (events, sink) = AsyncStream<ManualCameraWiFiJoin.Request?>.makeStream()
        owner.onRequest = { sink.yield($0) }
        var iterator = events.makeAsyncIterator()
        let task = Task { try await owner.join(ssid: "Osmo-Test", password: "synthetic-key") }
        let request = try #require(await iterator.next() ?? nil)
        try await clock.waitForSleeps(1)
        clock.advance(by: .seconds(120))
        do { try await task.value; Issue.record("Expired manual join succeeded") }
        catch ManualCameraWiFiJoin.Failure.timedOut {}
        #expect(owner.request == nil)
        #expect(!owner.confirm(id: request.id, hasCameraAddress: true))
    }

    @Test func unknownOrDifferentNetworkIdentityIsRejected() {
        #expect(!ManualCameraWiFiJoin.matchesIdentity(expectedSSID: "Osmo-First", observedSSID: ""))
        #expect(!ManualCameraWiFiJoin.matchesIdentity(expectedSSID: "", observedSSID: ""))
        #expect(!ManualCameraWiFiJoin.matchesIdentity(expectedSSID: "Osmo-First", observedSSID: "Osmo-Second"))
        #expect(ManualCameraWiFiJoin.matchesIdentity(expectedSSID: "Osmo-First", observedSSID: "Osmo-First"))
    }
}
