//
//  iTuneApiManager.swift
//  KDUpStreamer
//
//  Created by KavinduDissanayake on 2024-06-22.
//  All rights reserved for KDmobileApps.
//

import Foundation

public struct iTuneApiManager {
    /// Backward-compatible lookup by App Store track ID.
    public static func getAppInformation(appID: String) async throws -> iTuneResponse {
        try await getAppInformation(appID: appID, bundleId: nil, countryCode: nil, cacheBust: true, session: .shared)
    }

    /// Looks up App Store metadata by `appID` or `bundleId`, supporting regional storefronts and CDN cache-busting.
    public static func getAppInformation(
        appID: String? = nil,
        bundleId: String? = nil,
        countryCode: String? = nil,
        cacheBust: Bool = true,
        session: URLSession = .shared
    ) async throws -> iTuneResponse {
        let url = try buildLookupURL(
            appID: appID,
            bundleId: bundleId,
            countryCode: countryCode,
            cacheBust: cacheBust
        )

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await session.data(for: request)

        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw UpstreamButton.iTuneApiFailure.timeOut
        }

        do {
            let decoder = JSONDecoder()
            return try decoder.decode(iTuneResponse.self, from: data)
        } catch {
            throw UpstreamButton.iTuneApiFailure.dataNotFound
        }
    }

    static func buildLookupURL(
        appID: String? = nil,
        bundleId: String? = nil,
        countryCode: String? = nil,
        cacheBust: Bool = true
    ) throws -> URL {
        let trimmedAppID = appID?.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBundleID = bundleId?.trimmingCharacters(in: .whitespacesAndNewlines)

        guard (trimmedAppID?.isEmpty == false) || (trimmedBundleID?.isEmpty == false) else {
            throw UpstreamButton.iTuneApiFailure.wrongURL
        }

        var components = URLComponents()
        components.scheme = "https"
        components.host = "itunes.apple.com"

        if let country = countryCode?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
           !country.isEmpty {
            components.path = "/\(country)/lookup"
        } else {
            components.path = "/lookup"
        }

        var queryItems: [URLQueryItem] = []
        if let id = trimmedAppID, !id.isEmpty {
            queryItems.append(URLQueryItem(name: "id", value: id))
        } else if let bundle = trimmedBundleID, !bundle.isEmpty {
            queryItems.append(URLQueryItem(name: "bundleId", value: bundle))
        }

        if cacheBust {
            queryItems.append(URLQueryItem(name: "_ts", value: "\(Int(Date().timeIntervalSince1970))"))
        }

        components.queryItems = queryItems

        guard let url = components.url else {
            throw UpstreamButton.iTuneApiFailure.wrongURL
        }
        return url
    }
}
