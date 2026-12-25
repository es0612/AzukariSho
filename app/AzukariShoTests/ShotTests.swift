import SwiftUI
import Testing
import UIKit
@testable import AzukariSho

@MainActor
struct ShotTests {
    @Test func shots() async throws {
        func made(_ kind: EntryKind, _ title: String = "スイミングのゴーグル", _ amount: String = "1800") -> AskFlow {
            AskFlow(certificates: .sample, draft: AskDraft(kind: kind, certificateID: 2, title: title, amountText: amount))
        }
        func after(_ kind: EntryKind, _ reply: Reply?) -> AskFlow {
            var f = made(kind); f.hand(); if let reply { f.answer(reply) }; return f
        }
        try await shot(AskFlow(certificates: .sample), "01-draft-empty")
        try await shot(made(.use), "02-draft-ready")
        try await shot(after(.use, nil), "03-ask")
        try await shot(after(.use, .sealed), "04-sealed")
        try await shot(after(.use, .talk), "05-talk")
        try await shot(after(.past, nil), "06-past-ask")
        try await shot(after(.past, .talk), "07-past-talk")
        try await shot(after(.bank, nil), "08-bank-ask")
        try await shot(made(.use), "09-draft-dark", dark: true)
        try await shot(after(.use, nil), "10-ask-large", size: .accessibility2)
        try await shot(after(.use, nil), "11-ask-max", size: .accessibility5)
        try await shot(made(.use), "12-draft-large", size: .accessibility2)
        try await shot(after(.use, .sealed), "13-sealed-large", size: .accessibility2)
    }

    private func shot(_ flow: AskFlow, _ name: String, dark: Bool = false, size: DynamicTypeSize = .large) async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        window.overrideUserInterfaceStyle = dark ? .dark : .light
        window.rootViewController = UIHostingController(rootView: AskView(flow: flow).dynamicTypeSize(size))
        window.makeKeyAndVisible()
        try await Task.sleep(for: .seconds(1))
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: URL(fileURLWithPath: "/tmp/shots/\(name).png"))
    }
}
