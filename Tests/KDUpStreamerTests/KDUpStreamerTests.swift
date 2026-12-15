//
//  KDUpStreamerTests.swift
//  KDUpStreamer
//
//  Created by KavinduDissanayake on 2024-06-22.
//  All rights reserved for KDmobileApps.
//

import XCTest
import SwiftUI
@testable import KDUpStreamer

// MARK: - Mock URLProtocol for Deterministic End-to-End API Tests

private final class MockITunesURLProtocol: URLProtocol {
    private static let lock = NSLock()
    private static var _requestHandler: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))?

    static var requestHandler: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return _requestHandler
        }
        set {
            lock.lock()
            _requestHandler = newValue
            lock.unlock()
        }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.requestHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

private final class LockedValue<T>: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: T

    init(_ value: T) { self.storage = value }

    var value: T {
        get {
            lock.lock()
            defer { lock.unlock() }
            return storage
        }
        set {
            lock.lock()
            storage = newValue
            lock.unlock()
        }
    }
}

final class KDUpStreamerTests: XCTestCase {

    private func makeMockSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockITunesURLProtocol.self]
        return URLSession(configuration: config)
    }

    private func makeIsolatedReminderStore() -> UpdateReminderStore {
        let suiteName = "KDUpStreamerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        return UpdateReminderStore(defaults: defaults)
    }

    // MARK: - Semantic Version Comparison Tests

    func testVersionComparatorDetectsNewerVersionsAccurately() {
        XCTAssertTrue(VersionComparator.isStoreVersionNewer(storeVersion: "1.4.0", currentVersion: "1.3.0"))
        XCTAssertTrue(VersionComparator.isStoreVersionNewer(storeVersion: "1.10.0", currentVersion: "1.2.0"))
        XCTAssertTrue(VersionComparator.isStoreVersionNewer(storeVersion: "2.0", currentVersion: "1.9.9"))
        XCTAssertTrue(VersionComparator.isStoreVersionNewer(storeVersion: "v1.3.1", currentVersion: "1.3"))
    }

    func testVersionComparatorDoesNotFalseTriggerOnEqualOrOlderStoreVersion() {
        // Equal even with different trailing zero count
        XCTAssertFalse(VersionComparator.isStoreVersionNewer(storeVersion: "1.3", currentVersion: "1.3.0"))
        XCTAssertFalse(VersionComparator.isStoreVersionNewer(storeVersion: "1.3.0", currentVersion: "1.3"))

        // Local TestFlight / Xcode build is newer than live App Store version
        XCTAssertFalse(VersionComparator.isStoreVersionNewer(storeVersion: "1.3.0", currentVersion: "1.4.0"))
        XCTAssertFalse(VersionComparator.isStoreVersionNewer(storeVersion: "1.2.9", currentVersion: "2.0.0-beta1"))

        // Missing or unparseable version strings fail closed safely
        XCTAssertFalse(VersionComparator.isStoreVersionNewer(storeVersion: "", currentVersion: "1.0.0"))
        XCTAssertFalse(VersionComparator.isStoreVersionNewer(storeVersion: "1.0.0", currentVersion: "Not Found"))
    }

    // MARK: - Lookup URL Builder Tests

    func testLookupURLWithAppIDAndRegionalStorefront() throws {
        let url = try iTuneApiManager.buildLookupURL(
            appID: "987654321",
            bundleId: nil,
            countryCode: "LK",
            cacheBust: true
        )
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        XCTAssertEqual(components?.host, "itunes.apple.com")
        XCTAssertEqual(components?.path, "/lk/lookup")
        XCTAssertEqual(components?.queryItems?.first(where: { $0.name == "id" })?.value, "987654321")
        XCTAssertNotNil(components?.queryItems?.first(where: { $0.name == "_ts" })?.value)
    }

    func testLookupURLWithBundleIDAndNoCountry() throws {
        let url = try iTuneApiManager.buildLookupURL(
            appID: nil,
            bundleId: "com.kdmobileapps.demo",
            countryCode: nil,
            cacheBust: false
        )
        XCTAssertEqual(url.absoluteString, "https://itunes.apple.com/lookup?bundleId=com.kdmobileapps.demo")
    }

    func testLookupURLThrowsWhenBothAppIDAndBundleIDMissing() {
        XCTAssertThrowsError(
            try iTuneApiManager.buildLookupURL(appID: "  ", bundleId: nil)
        ) { error in
            XCTAssertEqual(error as? UpstreamButton.iTuneApiFailure, .wrongURL)
        }
    }

    // MARK: - End-to-End Fetch, Decode, SemVer & Policy Lifecycle Tests

    func testEndToEndUpdateAvailableFlowWithBundleIdAndSoftPolicy() async {
        let session = makeMockSession()
        let capturedURL = LockedValue<URL?>(nil)

        MockITunesURLProtocol.requestHandler = { request in
            capturedURL.value = request.url
            let json = """
            {
              "resultCount": 1,
              "results": [
                {
                  "trackId": 123456789,
                  "bundleId": "com.kd.app",
                  "trackName": "KD Demo",
                  "version": "2.1.0",
                  "releaseNotes": "Faster performance and new dark theme.",
                  "description": "Full app description.",
                  "trackViewUrl": "https://apps.apple.com/app/id123456789"
                }
              ]
            }
            """.data(using: .utf8)!
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, json)
        }

        let upstream = UpstreamButton.Upstream(
            appId: nil,
            bundleId: "com.kd.app",
            countryCode: "us",
            currentVersion: "2.0.5",
            session: session,
            autoFetch: false
        )

        await upstream.fetchStatus()

        XCTAssertEqual(capturedURL.value?.path, "/us/lookup")
        XCTAssertTrue(upstream.isUpdateAvailable)
        XCTAssertEqual(upstream.updateStatus, .updateAvailable)
        // Backward compatibility: fetchStatus must not auto-mutate showUpstreamView
        XCTAssertFalse(upstream.showUpstreamView)
        XCTAssertEqual(upstream.data.version, "2.1.0")
        XCTAssertEqual(upstream.data.trackId, 123456789)
        XCTAssertEqual(upstream.data.releaseNotes, "Faster performance and new dark theme.")
        XCTAssertNil(upstream.lastError)

        // End-to-end policy + reminder store flow
        let store = makeIsolatedReminderStore()
        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)

        // Initially prompts under soft policy
        XCTAssertTrue(upstream.shouldShowPrompt(policy: .soft(remindAfterDays: 3), reminderStore: store, now: baseDate))

        // Snooze for 3 days -> suppressed at +2 days, shown again at +4 days
        store.snooze(days: 3, now: baseDate)
        XCTAssertFalse(upstream.shouldShowPrompt(
            policy: .soft(remindAfterDays: 3),
            reminderStore: store,
            now: baseDate.addingTimeInterval(2 * 86_400)
        ))
        XCTAssertTrue(upstream.shouldShowPrompt(
            policy: .soft(remindAfterDays: 3),
            reminderStore: store,
            now: baseDate.addingTimeInterval(4 * 86_400)
        ))

        // Skip v2.1.0 -> suppressed under soft policy, BUT still enforced under .force policy, and shown again for v2.2.0
        store.skip(version: "2.1.0")
        XCTAssertFalse(upstream.shouldShowPrompt(
            policy: .soft(remindAfterDays: 3, allowSkipVersion: true),
            reminderStore: store,
            now: baseDate.addingTimeInterval(5 * 86_400)
        ))
        XCTAssertTrue(upstream.shouldShowPrompt(
            policy: .force,
            reminderStore: store,
            now: baseDate.addingTimeInterval(5 * 86_400)
        ))
        XCTAssertTrue(store.shouldPrompt(forVersion: "2.2.0", policy: .soft(), now: baseDate.addingTimeInterval(5 * 86_400)))
    }

    func testEndToEndNoFalsePositiveWhenInstalledVersionIsNewer() async {
        let session = makeMockSession()
        MockITunesURLProtocol.requestHandler = { request in
            // Omitting optional keys like releaseNotes (common on v1.0 App Store releases)
            let json = """
            {
              "results": [
                {
                  "version": "1.3.0",
                  "trackViewUrl": "https://apps.apple.com/app/id123"
                }
              ]
            }
            """.data(using: .utf8)!
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, json)
        }

        let upstream = UpstreamButton.Upstream(
            appId: "123",
            currentVersion: "1.4.0",
            session: session,
            autoFetch: false
        )
        await upstream.fetchStatus()

        XCTAssertFalse(upstream.isUpdateAvailable)
        XCTAssertEqual(upstream.updateStatus, .updateNotAvailable)
        XCTAssertFalse(upstream.showUpstreamView)
        XCTAssertEqual(upstream.data.releaseNotes, "")
        XCTAssertFalse(upstream.shouldShowPrompt(policy: .force, reminderStore: makeIsolatedReminderStore()))
    }

    func testEndToEndHandlesHTTPErrorAndEmptyResults() async {
        let session = makeMockSession()
        MockITunesURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 503, httpVersion: nil, headerFields: nil)!
            return (response, Data())
        }

        let upstream = UpstreamButton.Upstream(
            appId: "123",
            currentVersion: "1.0.0",
            session: session,
            autoFetch: false
        )
        await upstream.fetchStatus()
        XCTAssertEqual(upstream.lastError, .timeOut)
        XCTAssertFalse(upstream.isUpdateAvailable)

        // Empty results array -> .dataNotFound
        MockITunesURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, #"{"results":[]}"#.data(using: .utf8)!)
        }
        await upstream.fetchStatus()
        XCTAssertEqual(upstream.lastError, .dataNotFound)
        XCTAssertFalse(upstream.isUpdateAvailable)
    }

    // MARK: - Backward Compatibility & UI Modifier Smoke Tests

    func testUpstreamConfigDefaultsAndCustomization() {
        let defaults = UpstreamConfig()
        XCTAssertEqual(defaults.defaultButtonBackgroundColor, .blue)
        XCTAssertEqual(defaults.defaultButtonTextColor, .white)
        XCTAssertEqual(defaults.defaultButtonCornerRadius, 12)
        XCTAssertEqual(defaults.defaultButtonHeight, 50)
        XCTAssertEqual(defaults.headerTextColor, .primary)
        XCTAssertEqual(defaults.contentTextColor, .primary)
        XCTAssertEqual(defaults.contentCornerRadius, 12)

        let custom = UpstreamConfig(
            defaultButtonBackgroundColor: .red,
            defaultButtonTextColor: .black,
            defaultButtonCornerRadius: 20,
            defaultButtonHeight: 60,
            headerTextColor: .green,
            contentTextColor: .yellow,
            contentCornerRadius: 8
        )
        XCTAssertEqual(custom.defaultButtonBackgroundColor, .red)
        XCTAssertEqual(custom.defaultButtonTextColor, .black)
        XCTAssertEqual(custom.defaultButtonCornerRadius, 20)
        XCTAssertEqual(custom.defaultButtonHeight, 60)
        XCTAssertEqual(custom.headerTextColor, .green)
        XCTAssertEqual(custom.contentTextColor, .yellow)
        XCTAssertEqual(custom.contentCornerRadius, 8)
    }

    func testUpstreamButtonViewAndModifiersCompileAndConstruct() {
        let upstream = UpstreamButton.Upstream(appId: "123456", currentVersion: "1.0.0", autoFetch: false)
        let store = makeIsolatedReminderStore()

        let view1 = UpstreamButtonView(upstream: upstream, displaySections: .all)
        let view2 = UpstreamButtonView(upstream: upstream, customButtonView: Text("Update"), displaySections: .onlyButton)
        let config = UpstreamConfig(defaultButtonHeight: 70)
        let view3 = UpstreamButtonView(upstream: upstream, displaySections: .whatsNewOnly, config: config)
        let view4 = UpstreamButtonView(upstream: upstream, customButtonView: Text("Update"), displaySections: .descriptionOnly, config: config)

        let alertWrapped = Text("Root").upStreamerAlert(upstream: upstream, policy: .soft(), reminderStore: store)
        let sheetWrapped = Text("Root").upStreamerSheet(upstream: upstream, policy: .force, reminderStore: store)

        XCTAssertNotNil(view1)
        XCTAssertNotNil(view2)
        XCTAssertNotNil(view3)
        XCTAssertNotNil(view4)
        XCTAssertNotNil(alertWrapped)
        XCTAssertNotNil(sheetWrapped)
    }
}
