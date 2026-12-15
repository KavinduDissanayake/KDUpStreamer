//
//  UpstreamButton.swift
//  KDUpStreamer
//
//  Created by KavinduDissanayake on 2024-06-22.
//  All rights reserved for KDmobileApps.
//

import SwiftUI
import Combine

public class UpstreamButton {

    public class Upstream: ObservableObject {

        @Published public var data: ResultResponse = .init()
        @Published public var showUpstreamView: Bool = false
        @Published public var updateStatus: UpdateStatus = .updateNotAvailable
        @Published public var lastError: iTuneApiFailure? = nil

        public let appId: String?
        public let bundleId: String?
        public let countryCode: String?

        private let session: URLSession
        private let currentVersionProvider: () -> String

        /// Backward-compatible initializer using an App Store numeric app ID.
        public convenience init(appId: String) {
            self.init(
                appId: appId,
                bundleId: nil,
                countryCode: nil,
                currentVersion: nil,
                session: .shared,
                autoFetch: true
            )
        }

        /// Full initializer supporting automatic `Bundle.main.bundleIdentifier` lookup, regional storefronts, and custom sessions.
        public init(
            appId: String? = nil,
            bundleId: String? = Bundle.main.bundleIdentifier,
            countryCode: String? = nil,
            currentVersion: String? = nil,
            session: URLSession = .shared,
            autoFetch: Bool = true
        ) {
            self.appId = appId
            self.bundleId = bundleId
            self.countryCode = countryCode
            self.session = session
            self.currentVersionProvider = {
                currentVersion ?? UIApplication.appVersion
            }

            if autoFetch {
                Task {
                    await fetchStatus()
                }
            }
        }

        /// Backward-compatible fetch using an explicit `appID`.
        public func fetchStatus(appID: String) async {
            await performFetch(appID: appID, bundleId: nil)
        }

        /// Fetches App Store version metadata using the configured `appId` or `bundleId`.
        public func fetchStatus() async {
            await performFetch(appID: appId, bundleId: bundleId)
        }

        private func performFetch(appID: String?, bundleId: String?) async {
            do {
                let response = try await iTuneApiManager.getAppInformation(
                    appID: appID,
                    bundleId: bundleId,
                    countryCode: countryCode,
                    cacheBust: true,
                    session: session
                )

                let installedVersion = currentVersionProvider()
                if let firstResult = response.results.first {
                    let newerAvailable = VersionComparator.isStoreVersionNewer(
                        storeVersion: firstResult.version,
                        currentVersion: installedVersion
                    )
                    await MainActor.run {
                        if newerAvailable {
                            self.data = firstResult
                            self.updateStatus = .updateAvailable
                        } else {
                            self.updateStatus = .updateNotAvailable
                        }
                        self.lastError = nil
                    }
                } else {
                    await MainActor.run {
                        self.updateStatus = .updateNotAvailable
                        self.lastError = .dataNotFound
                    }
                }
            } catch let apiError as iTuneApiFailure {
                await MainActor.run {
                    self.lastError = apiError
                }
            } catch {
                await MainActor.run {
                    self.lastError = .unknownError
                }
            }
        }

        public var isUpdateAvailable: Bool {
            updateStatus == .updateAvailable
        }

        /// Evaluates whether an update prompt should currently be shown based on `isUpdateAvailable` and `UpdateReminderStore`.
        public func shouldShowPrompt(
            policy: UpdatePolicy = .soft(),
            reminderStore: UpdateReminderStore = UpdateReminderStore(),
            now: Date = Date()
        ) -> Bool {
            guard isUpdateAvailable else { return false }
            return reminderStore.shouldPrompt(forVersion: data.version, policy: policy, now: now)
        }
    }

    public enum UpdateStatus: Equatable, Sendable {
        case updateAvailable
        case updateNotAvailable
    }

    public enum iTuneApiFailure: Error, LocalizedError, Equatable, Sendable {
        case dataNotFound
        case wrongURL
        case timeOut
        case unknownError

        public var errorDescription: String? {
            switch self {
            case .dataNotFound:
                return "Data not found."
            case .wrongURL:
                return "The URL is incorrect."
            case .timeOut:
                return "The request timed out."
            case .unknownError:
                return "An unknown error occurred."
            }
        }
    }
}
