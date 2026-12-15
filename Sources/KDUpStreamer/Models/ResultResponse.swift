//
//  ResultResponse.swift
//  KDUpStreamer
//
//  Created by KavinduDissanayake on 2024-06-22.
//  All rights reserved for KDmobileApps.
//

import Foundation

public struct ResultResponse: Codable, Equatable, Sendable {
    public var releaseNotes: String
    public var description: String
    public var version: String
    public var trackViewUrl: String
    public var trackId: Int?
    public var bundleId: String?
    public var trackName: String?

    public init(
        releaseNotes: String = "",
        description: String = "",
        version: String = "",
        trackViewUrl: String = "",
        trackId: Int? = nil,
        bundleId: String? = nil,
        trackName: String? = nil
    ) {
        self.releaseNotes = releaseNotes
        self.description = description
        self.version = version
        self.trackViewUrl = trackViewUrl
        self.trackId = trackId
        self.bundleId = bundleId
        self.trackName = trackName
    }

    enum CodingKeys: String, CodingKey {
        case releaseNotes
        case description
        case version
        case trackViewUrl
        case trackId
        case bundleId
        case trackName
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.releaseNotes = try container.decodeIfPresent(String.self, forKey: .releaseNotes) ?? ""
        self.description = try container.decodeIfPresent(String.self, forKey: .description) ?? ""
        self.version = try container.decodeIfPresent(String.self, forKey: .version) ?? ""
        self.trackViewUrl = try container.decodeIfPresent(String.self, forKey: .trackViewUrl) ?? ""
        self.trackId = try container.decodeIfPresent(Int.self, forKey: .trackId)
        self.bundleId = try container.decodeIfPresent(String.self, forKey: .bundleId)
        self.trackName = try container.decodeIfPresent(String.self, forKey: .trackName)
    }
}
