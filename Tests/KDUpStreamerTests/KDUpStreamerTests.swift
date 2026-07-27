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

final class KDUpStreamerTests: XCTestCase {
    func testFetchStatus() async {
        let upstream = UpstreamButton.Upstream(appId: "123456")
        await upstream.fetchStatus(appID: "123456")
        // Write your assertions here
    }
    
    func testUpstreamConfigDefaults() {
        let config = UpstreamConfig()
        XCTAssertEqual(config.defaultButtonBackgroundColor, .blue)
        XCTAssertEqual(config.defaultButtonTextColor, .white)
        XCTAssertEqual(config.defaultButtonCornerRadius, 12)
        XCTAssertEqual(config.defaultButtonHeight, 50)
        XCTAssertEqual(config.headerTextColor, .primary)
        XCTAssertEqual(config.contentTextColor, .primary)
        XCTAssertEqual(config.contentCornerRadius, 12)
    }
    
    func testUpstreamConfigCustomization() {
        let config = UpstreamConfig(
            defaultButtonBackgroundColor: .red,
            defaultButtonTextColor: .black,
            defaultButtonCornerRadius: 20,
            defaultButtonHeight: 60,
            headerTextColor: .green,
            contentTextColor: .yellow,
            contentCornerRadius: 8
        )
        XCTAssertEqual(config.defaultButtonBackgroundColor, .red)
        XCTAssertEqual(config.defaultButtonTextColor, .black)
        XCTAssertEqual(config.defaultButtonCornerRadius, 20)
        XCTAssertEqual(config.defaultButtonHeight, 60)
        XCTAssertEqual(config.headerTextColor, .green)
        XCTAssertEqual(config.contentTextColor, .yellow)
        XCTAssertEqual(config.contentCornerRadius, 8)
    }
    
    func testUpstreamButtonViewBackwardCompatibility() {
        let upstream = UpstreamButton.Upstream(appId: "123456")
        
        // 1. Initialize without customButtonView and without config
        let view1 = UpstreamButtonView(upstream: upstream, displaySections: .all)
        XCTAssertNotNil(view1)
        
        // 2. Initialize with customButtonView and without config
        let view2 = UpstreamButtonView(upstream: upstream, customButtonView: Text("Update"), displaySections: .onlyButton)
        XCTAssertNotNil(view2)
        
        // 3. Initialize without customButtonView and with custom config
        let config = UpstreamConfig(defaultButtonHeight: 70)
        let view3 = UpstreamButtonView(upstream: upstream, displaySections: .all, config: config)
        XCTAssertNotNil(view3)
        
        // 4. Initialize with customButtonView and with custom config
        let view4 = UpstreamButtonView(upstream: upstream, customButtonView: Text("Update"), displaySections: .onlyButton, config: config)
        XCTAssertNotNil(view4)
    }
}
