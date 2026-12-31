// SPDX-License-Identifier: GPL-3.0-only
// Offline support. Almost everything in Pudd1e works on the
// device itself; only a few features need the internet
// (software update checks and downloads, sending feedback
// and feature-test results, and network diagnostics).
// This monitor lets
// those features say so right away when there is no network
// path, instead of waiting for a request to time out, while
// every other feature keeps working as usual. Wi-Fi file
// sharing is local-network only and is not gated by this.
import Foundation
import Network
import SwiftUI

final class NetworkStatus: ObservableObject {
    static let shared = NetworkStatus()

    /// True only once the system has reported that there is
    /// no usable network path. It starts false so the first
    /// moments after launch are never treated as offline
    /// before the first path report arrives.
    @Published private(set) var isOffline = false

    private let monitor = NWPathMonitor()
    private let lock = NSLock()
    private var confirmedOffline = false

    /// Thread-safe snapshot for work that runs off the main
    /// actor.
    var isOfflineNow: Bool {
        lock.lock()
        defer { lock.unlock() }
        return confirmedOffline
    }

    private init() {
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self else { return }
            let offline = path.status != .satisfied
            self.lock.lock()
            self.confirmedOffline = offline
            self.lock.unlock()
            DispatchQueue.main.async {
                if self.isOffline != offline {
                    self.isOffline = offline
                }
            }
        }
        monitor.start(queue: DispatchQueue(
            label: "com.poth0le.app.network-status"))
    }

    /// The one offline sentence, shared by every feature
    /// that needs the internet so the wording never drifts.
    static var offlineMessage: String {
        CL("オフラインのため、この機能は使えません。インターネットに接続してから、もう一度試してください。他の機能はそのまま使えます。",
           "You are offline, so this feature is unavailable. Connect to the internet and try again. Other features work as usual.",
           "当前处于离线状态，此功能无法使用。请连接互联网后重试。其他功能可照常使用。",
           "Estás sin conexión, así que esta función no está disponible. Conéctate a internet e inténtalo de nuevo. Las demás funciones funcionan como siempre.")
    }
}

/// The offline notice shown inside a feature that needs the
/// internet. It is a plain row in the feature's own list, in
/// the same style as the other notices, so the rest of the
/// screen stays usable.
struct OfflineNotice: View {
    var body: some View {
        Label(NetworkStatus.offlineMessage,
              systemImage: "wifi.slash")
            .font(.footnote)
            .foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true)
    }
}
