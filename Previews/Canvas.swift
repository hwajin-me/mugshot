import SwiftUI

// The preview target never launches the menu bar delegate or its services.
@main
struct MugshotCanvas: App {
    var body: some Scene {
        WindowGroup { SettingsGallery() }
    }
}

enum Samples {
    static let displays = [
        FusionDisplay(id: "internal", isBuiltIn: true, position: .zero),
        FusionDisplay(id: "studio", isBuiltIn: false, position: CGPoint(x: 1512, y: 0))
    ]
    static let cameras = [
        Cameras.Device(id: 0, name: "FaceTime HD", uniqueID: "demo-0", isContinuity: false),
        Cameras.Device(id: 1, name: "iPhone", uniqueID: "demo-1", isContinuity: true)
    ]
    static let coverage = [1.0, 1, 1, 0.5, 0, 0, 0, 1]
}

extension View {
    // Keep controls visually enabled, but don't dispatch actions to the real app.
    func canvas(width: CGFloat = 560) -> some View {
        self.padding().frame(width: width).fixedSize(horizontal: false, vertical: true)
            .allowsHitTesting(false)
    }
}

extension Samples {
    static let faceData = FaceData(
        vectors: 36, enrollments: 2, images: 18, bytes: 2_400_000, consistency: 0.91,
        learned: [.init(id: "demo", bucket: "dark", score: 0.82, date: 1_800_000_000, weight: 0.75)],
        history: [.init(date: 1_800_000_000, seconds: 0.8, kind: "sudo", outcome: "ok",
                        diagnostic: nil, score: 0.92, turn: false, shape: false)]
    )

    @MainActor static func form<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        Form(content: content).formStyle(.grouped).frame(width: 580, height: 560)
            .allowsHitTesting(false)
    }
}

// Use the picker in Live mode without handing clicks to installation or authentication actions.
struct SettingsGallery: View {
    @State private var page = SettingsView.Page.overview
    @State private var enrolled = true
    @State private var dark = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Picker("Page", selection: $page) {
                    ForEach(SettingsView.Page.allCases, id: \.self) { Text($0.title).tag($0) }
                }.frame(width: 300)
                Spacer()
                Toggle("Enrolled", isOn: $enrolled)
                Toggle("Dark", isOn: $dark)
            }.padding()
            Divider()
            SettingsView.canvas(page, enrolled: enrolled)
                .id(page.rawValue + String(enrolled))
        }
        .preferredColorScheme(dark ? .dark : .light)
    }
}

#Preview("Settings gallery") { SettingsGallery() }
