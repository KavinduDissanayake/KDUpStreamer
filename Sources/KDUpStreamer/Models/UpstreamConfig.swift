//
//  UpstreamConfig.swift
//  KDUpStreamer
//
//  Created by Kavindu Dissanayake on 2026-07-27.
//

import SwiftUI

/// Configuration class for customizing the KDUpStreamer button and view styling.
public class UpstreamConfig {
    public var defaultButtonBackgroundColor: Color
    public var defaultButtonTextColor: Color
    public var defaultButtonFont: Font
    public var defaultButtonCornerRadius: CGFloat
    public var defaultButtonHeight: CGFloat
    
    public var headerFont: Font
    public var headerTextColor: Color
    
    public var contentFont: Font
    public var contentTextColor: Color
    public var contentBackgroundColor: Color
    public var contentPadding: EdgeInsets
    public var contentCornerRadius: CGFloat
    
    public init(
        defaultButtonBackgroundColor: Color = .blue,
        defaultButtonTextColor: Color = .white,
        defaultButtonFont: Font = .body.bold(),
        defaultButtonCornerRadius: CGFloat = 12,
        defaultButtonHeight: CGFloat = 50,
        headerFont: Font = .largeTitle,
        headerTextColor: Color = .primary,
        contentFont: Font = .body,
        contentTextColor: Color = .primary,
        contentBackgroundColor: Color = Color(uiColor: .secondarySystemBackground),
        contentPadding: EdgeInsets = EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12),
        contentCornerRadius: CGFloat = 12
    ) {
        self.defaultButtonBackgroundColor = defaultButtonBackgroundColor
        self.defaultButtonTextColor = defaultButtonTextColor
        self.defaultButtonFont = defaultButtonFont
        self.defaultButtonCornerRadius = defaultButtonCornerRadius
        self.defaultButtonHeight = defaultButtonHeight
        self.headerFont = headerFont
        self.headerTextColor = headerTextColor
        self.contentFont = contentFont
        self.contentTextColor = contentTextColor
        self.contentBackgroundColor = contentBackgroundColor
        self.contentPadding = contentPadding
        self.contentCornerRadius = contentCornerRadius
    }
}
