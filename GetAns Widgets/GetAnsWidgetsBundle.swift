import WidgetKit
import SwiftUI

// MARK: - Widget bundle entry
// `@main` on the widget bundle. The watch app's main entry (`@main struct
// GetAns_Watch_AppApp: App`) lives in a separate target, so the two
// `@main`s don't collide.
//
// watchOS 26's complication picker only shows one widget per app in its
// gallery, regardless of how many we register, so the bundle keeps a
// single `LastResultWidget`. The 6 per-mode `QuickLaunchWidget`
// variants are still defined in `LastResultWidget.swift` for future use
// (e.g. an `AppIntentConfiguration`-based picker on watchOS 10+), but
// not registered here.
@main
struct GetAnsWidgetsBundle: WidgetBundle {
    var body: some Widget {
        LastResultWidget()
    }
}
