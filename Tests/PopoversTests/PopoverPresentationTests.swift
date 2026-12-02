import Popovers
import SwiftUI
import UIKit
import XCTest

@MainActor
final class PopoverPresentationTests: XCTestCase {
    private final class HarnessModel: ObservableObject {
        @Published var present = false
        var appearCount = 0
        var disappearCount = 0
    }

    private struct HarnessView: View {
        @ObservedObject var model: HarnessModel

        var body: some View {
            Text("Anchor")
                .frame(width: 100, height: 40)
                .popover(present: Binding(
                    get: { model.present },
                    set: { model.present = $0 }
                ), attributes: { att in
                    att.position = .absolute(originAnchor: .top, popoverAnchor: .top)
                    att.presentation.animation = .spring
                    att.presentation.transition = .opacity
                    att.rubberBandingMode = .none
                    att.screenEdgePadding = .zero
                }, view: {
                    Text("Picker")
                        .frame(width: 200, height: 48)
                        .onAppear { model.appearCount += 1 }
                        .onDisappear { model.disappearCount += 1 }
                })
        }
    }

    func testPopoverToggleAppearDisappearRepeatedly() async throws {
        let model = HarnessModel()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let rootVC = UIHostingController(rootView: HarnessView(model: model))
        window.rootViewController = rootVC
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        defer { window.isHidden = true }

        try await Task.sleep(nanoseconds: 150_000_000)

        for cycle in 1...3 {
            model.present = true
            try await Task.sleep(nanoseconds: 450_000_000)
            XCTAssertEqual(model.appearCount, cycle, "Cycle \(cycle): expected picker.onAppear")

            model.present = false
            try await Task.sleep(nanoseconds: 450_000_000)
            XCTAssertEqual(model.disappearCount, cycle, "Cycle \(cycle): expected picker.onDisappear")
        }
    }

    func testPopoverRapidToggleAndDismissFromInside() async throws {
        let model = HarnessModel()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let rootVC = UIHostingController(rootView: HarnessView(model: model))
        window.rootViewController = rootVC
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        defer { window.isHidden = true }

        try await Task.sleep(nanoseconds: 150_000_000)

        // Rapid toggles faster than dismissal animation
        for _ in 1...5 {
            model.present = true
            try await Task.sleep(nanoseconds: 120_000_000)
            model.present = false
            try await Task.sleep(nanoseconds: 120_000_000)
        }

        // Final open must reliably appear
        let appearBefore = model.appearCount
        model.present = true
        try await Task.sleep(nanoseconds: 350_000_000)
        XCTAssertGreaterThan(model.appearCount, appearBefore, "Final open after rapid toggles must trigger onAppear")

        // Final close must reliably disappear
        let disappearBefore = model.disappearCount
        model.present = false
        try await Task.sleep(nanoseconds: 500_000_000)
        XCTAssertGreaterThan(model.disappearCount, disappearBefore, "Final close must trigger onDisappear")
    }
}
