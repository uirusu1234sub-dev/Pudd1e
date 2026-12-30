// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e widget extension: hosts the Live Activity that keeps
// the Dynamic Island rendering. The timer text is rendered by
// the system, so it keeps updating while the app is suspended.
import ActivityKit
import SwiftUI
import WidgetKit

@main
struct Pudd1eWidgetBundle: WidgetBundle {
    var body: some Widget {
        IslandLiveActivity()
    }
}

struct IslandLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: IslandAttributes.self) { context in
            // Lock Screen / banner presentation.
            HStack(spacing: 12) {
                Image(systemName: "drop.fill")
                    .foregroundStyle(.cyan)
                Text("Pudd1e").font(.headline)
                Spacer()
                IslandTimerText(state: context.state)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding()
            .activityBackgroundTint(Color.black.opacity(0.35))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "drop.fill")
                        .foregroundStyle(.cyan)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    IslandTimerText(state: context.state)
                        .font(.headline.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Pudd1e")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } compactLeading: {
                Image(systemName: "drop.fill")
                    .foregroundStyle(.cyan)
            } compactTrailing: {
                IslandTimerText(state: context.state)
                    .font(.caption.monospacedDigit())
                    .frame(maxWidth: 52)
            } minimal: {
                Image(systemName: "drop.fill")
                    .foregroundStyle(.cyan)
            }
            .keylineTint(.cyan)
        }
    }
}

struct IslandTimerText: View {
    let state: IslandAttributes.ContentState
    var body: some View {
        if state.mode == 2 {
            Text("Pudd1e")
        } else {
            // System-rendered timer: keeps ticking in the Dynamic
            // Island without the app running.
            Text(timerInterval: state.startedAt...state.endsAt,
                 countsDown: state.mode == 1)
        }
    }
}
