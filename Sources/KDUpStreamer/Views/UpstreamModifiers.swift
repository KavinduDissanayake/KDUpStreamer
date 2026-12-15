//
//  UpstreamModifiers.swift
//  KDUpStreamer
//
//  Created by Kavindu Dissanayake on 2026-12-15.
//

import SwiftUI

// MARK: - Alert Modifier

public struct UpStreamerAlertModifier: ViewModifier {
    @ObservedObject private var upstream: UpstreamButton.Upstream
    private let policy: UpdatePolicy
    private let reminderStore: UpdateReminderStore
    private let alertTitle: String
    private let onUpdate: (() -> Void)?

    @Environment(\.scenePhase) private var scenePhase
    @State private var isPresented: Bool = false

    public init(
        upstream: UpstreamButton.Upstream,
        policy: UpdatePolicy = .soft(),
        reminderStore: UpdateReminderStore = UpdateReminderStore(),
        alertTitle: String = "Update Available",
        onUpdate: (() -> Void)? = nil
    ) {
        self.upstream = upstream
        self.policy = policy
        self.reminderStore = reminderStore
        self.alertTitle = alertTitle
        self.onUpdate = onUpdate
    }

    public func body(content: Content) -> some View {
        content
            .onAppear {
                refreshPresentation()
            }
            .onChange(of: upstream.updateStatus) { _ in
                refreshPresentation()
            }
            .onChange(of: upstream.data.version) { _ in
                refreshPresentation()
            }
            .onChange(of: scenePhase) { phase in
                if phase == .active {
                    refreshPresentation()
                }
            }
            .alert(alertTitle, isPresented: $isPresented) {
                Button("Update Now") {
                    handleUpdateTap()
                }

                if case let .soft(remindAfterDays, allowSkipVersion) = policy {
                    Button("Remind Me Later") {
                        reminderStore.snooze(days: remindAfterDays)
                        isPresented = false
                    }

                    if allowSkipVersion {
                        Button("Skip This Version", role: .cancel) {
                            reminderStore.skip(version: upstream.data.version)
                            isPresented = false
                        }
                    }
                }
            } message: {
                Text(alertMessage)
            }
    }

    private func handleUpdateTap() {
        if let onUpdate {
            onUpdate()
            // If custom handler kept the app foregrounded under .force, re-assert prompt on the next tick.
            if policy == .force {
                DispatchQueue.main.async {
                    if scenePhase == .active {
                        refreshPresentation()
                    }
                }
            }
        } else if let url = URL(string: upstream.data.trackViewUrl) {
            UIApplication.shared.open(url) { opened in
                if !opened && policy == .force {
                    DispatchQueue.main.async {
                        refreshPresentation()
                    }
                }
            }
        } else if policy == .force {
            DispatchQueue.main.async {
                refreshPresentation()
            }
        }
    }

    private var alertMessage: String {
        let versionLine = upstream.data.version.isEmpty
            ? "A newer version is available on the App Store."
            : "Version \(upstream.data.version) is now available on the App Store."
        let notes = upstream.data.releaseNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        return notes.isEmpty ? versionLine : "\(versionLine)\n\n\(notes)"
    }

    private func refreshPresentation() {
        isPresented = upstream.shouldShowPrompt(policy: policy, reminderStore: reminderStore)
    }
}

// MARK: - Sheet Modifier

public struct UpStreamerSheetModifier: ViewModifier {
    @ObservedObject private var upstream: UpstreamButton.Upstream
    private let policy: UpdatePolicy
    private let displaySections: UpstreamButtonView<EmptyView>.DisplaySections
    private let config: UpstreamConfig
    private let reminderStore: UpdateReminderStore

    @Environment(\.scenePhase) private var scenePhase
    @State private var isPresented: Bool = false

    public init(
        upstream: UpstreamButton.Upstream,
        policy: UpdatePolicy = .soft(),
        displaySections: UpstreamButtonView<EmptyView>.DisplaySections = .whatsNewOnly,
        config: UpstreamConfig = UpstreamConfig(),
        reminderStore: UpdateReminderStore = UpdateReminderStore()
    ) {
        self.upstream = upstream
        self.policy = policy
        self.displaySections = displaySections
        self.config = config
        self.reminderStore = reminderStore
    }

    public func body(content: Content) -> some View {
        content
            .onAppear {
                refreshPresentation()
            }
            .onChange(of: upstream.updateStatus) { _ in
                refreshPresentation()
            }
            .onChange(of: upstream.data.version) { _ in
                refreshPresentation()
            }
            .onChange(of: scenePhase) { phase in
                if phase == .active {
                    refreshPresentation()
                }
            }
            .sheet(isPresented: $isPresented) {
                NavigationView {
                    VStack(spacing: 16) {
                        UpstreamButtonView(
                            upstream: upstream,
                            displaySections: displaySections,
                            config: config
                        )

                        if case let .soft(remindAfterDays, allowSkipVersion) = policy {
                            HStack(spacing: 16) {
                                Button("Remind Me Later") {
                                    reminderStore.snooze(days: remindAfterDays)
                                    isPresented = false
                                }
                                .font(.subheadline)

                                if allowSkipVersion {
                                    Spacer()
                                    Button("Skip v\(upstream.data.version)") {
                                        reminderStore.skip(version: upstream.data.version)
                                        isPresented = false
                                    }
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                }
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding()
                    .navigationTitle(
                        upstream.data.version.isEmpty
                            ? "Update Available"
                            : "Update v\(upstream.data.version)"
                    )
                    .navigationBarTitleDisplayMode(.inline)
                }
                .navigationViewStyle(.stack)
                .interactiveDismissDisabled(policy == .force)
            }
    }

    private func refreshPresentation() {
        isPresented = upstream.shouldShowPrompt(policy: policy, reminderStore: reminderStore)
    }
}

// MARK: - View Extensions

public extension View {
    /// Automatically presents a native update alert when a newer App Store release is detected.
    func upStreamerAlert(
        upstream: UpstreamButton.Upstream,
        policy: UpdatePolicy = .soft(),
        reminderStore: UpdateReminderStore = UpdateReminderStore(),
        title: String = "Update Available",
        onUpdate: (() -> Void)? = nil
    ) -> some View {
        modifier(
            UpStreamerAlertModifier(
                upstream: upstream,
                policy: policy,
                reminderStore: reminderStore,
                alertTitle: title,
                onUpdate: onUpdate
            )
        )
    }

    /// Automatically presents a customizable update sheet when a newer App Store release is detected.
    func upStreamerSheet(
        upstream: UpstreamButton.Upstream,
        policy: UpdatePolicy = .soft(),
        displaySections: UpstreamButtonView<EmptyView>.DisplaySections = .whatsNewOnly,
        config: UpstreamConfig = UpstreamConfig(),
        reminderStore: UpdateReminderStore = UpdateReminderStore()
    ) -> some View {
        modifier(
            UpStreamerSheetModifier(
                upstream: upstream,
                policy: policy,
                displaySections: displaySections,
                config: config,
                reminderStore: reminderStore
            )
        )
    }
}
