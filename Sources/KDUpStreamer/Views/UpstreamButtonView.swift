import SwiftUI

public struct UpstreamButtonView<CustomButton: View>: View {
    @ObservedObject private var upstream: UpstreamButton.Upstream
    private let customButtonView: CustomButton?
    private let displaySections: DisplaySections
    private let config: UpstreamConfig
    
    public enum DisplaySections {
        case all
        case whatsNewOnly
        case descriptionOnly
        case onlyButton
    }
    
    // Initializer with custom button view
    public init(
        upstream: UpstreamButton.Upstream,
        customButtonView: CustomButton,
        displaySections: DisplaySections = .onlyButton,
        config: UpstreamConfig = UpstreamConfig()
    ) {
        self.upstream = upstream
        self.customButtonView = customButtonView
        self.displaySections = displaySections
        self.config = config
    }
    
    // Initializer without custom button view
    public init(
        upstream: UpstreamButton.Upstream,
        displaySections: DisplaySections = .all,
        config: UpstreamConfig = UpstreamConfig()
    ) where CustomButton == EmptyView {
        self.upstream = upstream
        self.customButtonView = nil
        self.displaySections = displaySections
        self.config = config
    }
    
    public var body: some View {
        VStack(alignment: .leading) {
            if displaySections != .onlyButton {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 30) {
                        if displaySections == .all || displaySections == .whatsNewOnly {
                            component(header: "What's New?", text: upstream.data.releaseNotes)
                        }
                        if displaySections == .all || displaySections == .descriptionOnly {
                            component(header: "Description", text: upstream.data.description)
                        }
                    }
                }
                
                Spacer()
            }
            
            if let customButtonView = customButtonView {
                customButtonView
            } else {
                defaultButton
            }
        }
    }
    
    private var defaultButton: some View {
        Button {
            if let url = URL(string: upstream.data.trackViewUrl) {
                UIApplication.shared.open(url)
            }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: config.defaultButtonCornerRadius)
                    .frame(height: config.defaultButtonHeight)
                    .foregroundColor(config.defaultButtonBackgroundColor)
                
                Text("Update Now")
                    .foregroundColor(config.defaultButtonTextColor)
                    .font(config.defaultButtonFont)
            }
        }
    }
    
    private func component(header: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(header)
                .font(config.headerFont)
                .bold()
                .foregroundColor(config.headerTextColor)
            
            Text(text)
                .font(config.contentFont)
                .padding(config.contentPadding)
                .foregroundColor(config.contentTextColor)
                .background(config.contentBackgroundColor)
                .cornerRadius(config.contentCornerRadius)
        }
    }
}
