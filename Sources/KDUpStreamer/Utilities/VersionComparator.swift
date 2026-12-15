//
//  VersionComparator.swift
//  KDUpStreamer
//
//  Created by Kavindu Dissanayake on 2026-12-15.
//

import Foundation

/// Compares semantic version strings safely (e.g. "1.10.0" > "1.2.0", "1.3.0" == "1.3").
public enum VersionComparator {
    /// Returns `true` strictly when `storeVersion` represents a newer release than `currentVersion`.
    public static func isStoreVersionNewer(storeVersion: String, currentVersion: String) -> Bool {
        let storeParts = parseComponents(from: storeVersion)
        let currentParts = parseComponents(from: currentVersion)

        guard !storeParts.isEmpty, !currentParts.isEmpty else {
            return false
        }

        let maxCount = max(storeParts.count, currentParts.count)
        for index in 0..<maxCount {
            let storeValue = index < storeParts.count ? storeParts[index] : 0
            let currentValue = index < currentParts.count ? currentParts[index] : 0
            if storeValue != currentValue {
                return storeValue > currentValue
            }
        }
        return false
    }

    private static func parseComponents(from rawVersion: String) -> [Int] {
        var trimmed = rawVersion.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix("v") {
            trimmed.removeFirst()
        }
        // Strip build/prerelease suffix if present (e.g. "1.4.0-beta1+42")
        if let separatorIndex = trimmed.firstIndex(where: { $0 == "-" || $0 == "+" }) {
            trimmed = String(trimmed[..<separatorIndex])
        }
        let tokens = trimmed.split(separator: ".")
        guard !tokens.isEmpty else { return [] }

        var values: [Int] = []
        values.reserveCapacity(tokens.count)
        for token in tokens {
            guard let intVal = Int(token) else { return [] }
            values.append(intVal)
        }
        return values
    }
}
