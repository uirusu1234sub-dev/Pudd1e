// SPDX-License-Identifier: GPL-3.0-only
// Shared between the app and the widget extension: the Live
// Activity that keeps the Dynamic Island rendering.
import ActivityKit
import Foundation

@available(iOS 16.2, *)
struct IslandAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// 0 = elapsed time, 1 = time remaining, 2 = simple mark.
        var mode: Int
        var startedAt: Date
        var endsAt: Date
    }
    var title: String
}
