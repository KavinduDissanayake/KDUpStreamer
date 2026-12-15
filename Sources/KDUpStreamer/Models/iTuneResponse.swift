//
//  iTuneResponse.swift
//  KDUpStreamer
//
//  Created by KavinduDissanayake on 2024-06-22.
//  All rights reserved for KDmobileApps.
//

import Foundation

public struct iTuneResponse: Codable, Equatable, Sendable {
    public var results: [ResultResponse]

    public init(results: [ResultResponse] = []) {
        self.results = results
    }
}
