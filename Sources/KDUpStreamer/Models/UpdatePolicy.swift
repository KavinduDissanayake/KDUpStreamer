//
//  UpdatePolicy.swift
//  KDUpStreamer
//
//  Created by Kavindu Dissanayake on 2026-12-15.
//

import Foundation

/// Controls how aggressively an available App Store update should be presented to the user.
public enum UpdatePolicy: Equatable, Sendable {
    /// Mandatory update: cannot be skipped or snoozed.
    case force
    /// Optional update: users can defer for `remindAfterDays` or optionally skip this version.
    case soft(remindAfterDays: Int = 3, allowSkipVersion: Bool = true)
}

/// Persists "Skip This Version" and "Remind Me Later" decisions across app launches.
public final class UpdateReminderStore: @unchecked Sendable {
    private let skippedVersionKey = "KDUpStreamer.skippedVersion"
    private let snoozedUntilKey = "KDUpStreamer.snoozedUntilTimestamp"
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var skippedVersion: String? {
        defaults.string(forKey: skippedVersionKey)
    }

    public var snoozedUntil: Date? {
        guard defaults.object(forKey: snoozedUntilKey) != nil else { return nil }
        let timestamp = defaults.double(forKey: snoozedUntilKey)
        return Date(timeIntervalSince1970: timestamp)
    }

    /// Marks a specific App Store version as skipped by the user.
    public func skip(version: String) {
        defaults.set(version, forKey: skippedVersionKey)
    }

    /// Snoozes update prompts for the given number of days from `now`.
    public func snooze(days: Int, now: Date = Date()) {
        let clampedDays = max(0, days)
        let targetDate = now.addingTimeInterval(TimeInterval(clampedDays) * 86_400)
        defaults.set(targetDate.timeIntervalSince1970, forKey: snoozedUntilKey)
    }

    /// Clears any stored skip or snooze preferences.
    public func reset() {
        defaults.removeObject(forKey: skippedVersionKey)
        defaults.removeObject(forKey: snoozedUntilKey)
    }

    /// Determines whether an update prompt should be shown for `storeVersion` under `policy`.
    public func shouldPrompt(forVersion storeVersion: String, policy: UpdatePolicy, now: Date = Date()) -> Bool {
        guard !storeVersion.isEmpty else { return false }

        switch policy {
        case .force:
            return true
        case let .soft(_, allowSkipVersion):
            if allowSkipVersion, skippedVersion == storeVersion {
                return false
            }
            if let snoozedUntil, now < snoozedUntil {
                return false
            }
            return true
        }
    }
}
