// SPDX-License-Identifier: GPL-3.0-only
// Pudd1eShare — bring-two-iPhones-close sharing, Pudd1e's
// own mechanism. This is not NameDrop, AirDrop or Quick
// Start: no Apple proximity feature is invoked.
//
// The sending side presses the Pudd1eShare button. That
// iPhone advertises a Pudd1e Bluetooth Low Energy service
// while the sheet is open. The receiving side presses
// nothing: Pudd1e listens for that service by itself while
// the app is open (and, once Bluetooth permission has been
// granted, while it is in the background), watches the
// signal strength (RSSI), and when the iPhones are brought
// close enough that the signal stays strong it connects by
// itself and receives the unified settings code (preset
// state and profile values together, device identifiers
// already removed by the caller). The receiving screen then
// opens by itself with the grains streaming in. Nothing is
// applied on receipt: the receiving side confirms first,
// and restoration is only staged, exactly like every other
// restore path. Works offline and on models without a
// U1/U2 chip, since Bluetooth Low Energy is the only radio
// involved. A third-party app cannot receive while it has
// never been opened, after it has been force-quit, or
// before Bluetooth permission has been granted once.
import AVFoundation
import Combine
import CoreBluetooth
import SwiftUI
import UIKit

enum NearbyShareMode: Identifiable {
    /// Pudd1eShare: the sending side presses the button
    /// and this iPhone advertises its settings.
    case share
    /// Passive receiving: no button is pressed.
    case receive
    var id: String {
        switch self {
        case .share: return "share"
        case .receive: return "receive"
        }
    }
}

/// Wire format: a 12-byte header ("PD1", version, payload
/// length and CRC-32, big-endian) followed by the settings
/// code as UTF-8. The stream is split into whatever chunk
/// size the Bluetooth link accepts.
enum NearbySharePacket {
    static let headerSize = 12
    static let maxPayload = 1_000_000
    /// The name a sending iPhone advertises in
    /// Pudd1eShare mode.
    static let advertisementName = "Pudd1eShare"
    /// Signal strength at or above which the iPhones count
    /// as brought together. Touching or nearly touching
    /// iPhones typically read about -30 to -50 dBm; across a
    /// room is nearer -70 dBm, so -55 keeps the trigger to
    /// arm's reach and closer.
    static let proximityThreshold = -55
    /// Consecutive strong readings required, so one lucky
    /// sample from across the room cannot trigger a send.
    static let proximitySamples = 2

    static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFF_FFFF
        for byte in data {
            crc ^= UInt32(byte)
            for _ in 0..<8 {
                crc = (crc >> 1) ^ (0xEDB8_8320 & (0 &- (crc & 1)))
            }
        }
        return crc ^ 0xFFFF_FFFF
    }

    static func stream(for code: String) -> Data? {
        let payload = Data(code.utf8)
        guard !payload.isEmpty, payload.count <= maxPayload
        else { return nil }
        var data = Data([0x50, 0x44, 0x31, 0x01]) // "PD1", v1
        var length = UInt32(payload.count).bigEndian
        var crc = crc32(payload).bigEndian
        withUnsafeBytes(of: &length) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: &crc) { data.append(contentsOf: $0) }
        data.append(payload)
        return data
    }

    /// Returns the code once a complete, CRC-checked stream
    /// has arrived; nil while more bytes are needed or when
    /// the stream is not a Pudd1e packet.
    static func decode(_ data: Data) -> String? {
        guard data.count >= headerSize,
              data[0] == 0x50, data[1] == 0x44,
              data[2] == 0x31, data[3] == 0x01 else { return nil }
        let length = data[4..<8].reduce(UInt32(0)) {
            ($0 << 8) | UInt32($1)
        }
        let crc = data[8..<12].reduce(UInt32(0)) {
            ($0 << 8) | UInt32($1)
        }
        guard length > 0, Int(length) <= maxPayload,
              data.count >= headerSize + Int(length) else { return nil }
        let payload = data.subdata(
            in: headerSize..<(headerSize + Int(length)))
        guard crc32(payload) == crc else { return nil }
        return String(data: payload, encoding: .utf8)
    }

    static func expectedLength(_ data: Data) -> Int? {
        guard data.count >= headerSize,
              data[0] == 0x50, data[1] == 0x44,
              data[2] == 0x31, data[3] == 0x01 else { return nil }
        let length = data[4..<8].reduce(UInt32(0)) {
            ($0 << 8) | UInt32($1)
        }
        guard length > 0, Int(length) <= maxPayload else { return nil }
        return headerSize + Int(length)
    }
}

@MainActor
final class NearbyShareEngine: NSObject, ObservableObject {
    enum State: Equatable {
        case idle
        case bluetoothOff
        case unauthorized
        case unsupported
        /// Advertising (sending) or scanning (receiving).
        case waiting
        /// A sender is in range but not yet close enough.
        case found(rssi: Int)
        case connecting
        case transferring(progress: Double)
        case done
        case timedOut
        case failed
    }

    @Published private(set) var state: State = .idle

    /// Whether Bluetooth permission has already been
    /// granted, so passive listening can start without
    /// putting a permission prompt in front of someone who
    /// has not asked for anything.
    static var bluetoothAuthorized: Bool {
        CBCentralManager.authorization == .allowedAlways
    }

    private let mode: NearbyShareMode
    private let code: String
    /// Passive receiving has no overall time limit: it
    /// listens until a sender is brought close. Only a
    /// connection or transfer that stalls times out.
    private let passive: Bool
    private let onReceive: (String) -> Void

    private static let serviceUUID =
        CBUUID(string: "9F3A2B10-7C4D-4E5A-8B1C-2D3E4F5A6B7C")
    private static let characteristicUUID =
        CBUUID(string: "9F3A2B10-7C4D-4E5A-8B1C-2D3E4F5A6B7D")
    private static let restoreIdentifier =
        "com.poth0le.app.Pudd1eShareReceiver"

    private var peripheralManager: CBPeripheralManager?
    private var characteristic: CBMutableCharacteristic?
    private var outgoing = Data()
    private var outgoingOffset = 0
    private var outgoingTotal = 0
    private var outgoingProgress = 0.0
    private var outgoingComplete = false

    private var centralManager: CBCentralManager?
    private var peer: CBPeripheral?
    private var lastPeerRSSI = -127
    private var lastPeerSeen = Date.distantPast
    private var strongSamples = 0
    private var incoming = Data()
    private var incomingProgress = 0.0
    private var incomingComplete = false
    private var receivedCode: String?
    private var deliveredReceivedCode = false

    private var transferStarted = false
    private var lastProgress = 0.0
    private var announcedFound = false
    private var finished = false
    private var timeout: Timer?

    init(mode: NearbyShareMode, code: String,
         passive: Bool = false,
         onReceive: @escaping (String) -> Void) {
        self.mode = mode
        self.code = code
        self.passive = passive
        self.onReceive = onReceive
        super.init()
    }

    func start() {
        guard state == .idle else { return }
        state = .waiting
        if !passive {
            armTimeout(seconds: 120)
        }
        switch mode {
        case .share:
            peripheralManager = CBPeripheralManager(
                delegate: self, queue: .main)
        case .receive:
            var options: [String: Any] = [
                CBCentralManagerOptionShowPowerAlertKey: false,
            ]
            if passive {
                // Lets iOS wake or relaunch the app for
                // Pudd1eShare events while it is in the
                // background, together with the
                // bluetooth-central background mode.
                options[CBCentralManagerOptionRestoreIdentifierKey] =
                    Self.restoreIdentifier
            }
            centralManager = CBCentralManager(
                delegate: self, queue: .main, options: options)
        }
    }

    func stop() {
        timeout?.invalidate()
        timeout = nil
        peripheralManager?.stopAdvertising()
        peripheralManager = nil
        centralManager?.stopScan()
        if let peer {
            centralManager?.cancelPeripheralConnection(peer)
        }
        centralManager = nil
        peer = nil
    }

    /// Whether the fallback connection button should be
    /// offered on a manually opened receiving screen: a
    /// sender has been found, but the iPhones have not yet
    /// been brought close enough to trigger the automatic
    /// connection. Passive receiving never needs it.
    var canConnectNow: Bool {
        guard mode == .receive, peer != nil, !finished,
              !transferStarted else { return false }
        if case .found = state { return true }
        return false
    }

    /// Fallback for when the signal never quite reaches the
    /// threshold (a thick case, a noisy room): connect to
    /// the sender already found, without bringing the
    /// iPhones any closer.
    func connectNow() {
        guard mode == .receive, let peer,
              let centralManager, !finished else { return }
        if case .connecting = state { return }
        state = .connecting
        if passive {
            armTimeout(seconds: 60)
        }
        centralManager.stopScan()
        centralManager.connect(peer)
    }

    private func armTimeout(seconds: TimeInterval) {
        timeout?.invalidate()
        timeout = Timer.scheduledTimer(
            withTimeInterval: seconds, repeats: false
        ) { [weak self] _ in
            Task { @MainActor in self?.timeOut() }
        }
    }

    private func timeOut() {
        guard !finished else { return }
        state = .timedOut
        stop()
    }

    private func fail() {
        guard !finished else { return }
        state = .failed
        stop()
    }

    private func succeed() {
        guard !finished else { return }
        finished = true
        state = .done
        UINotificationFeedbackGenerator()
            .notificationOccurred(.success)
        timeout?.invalidate()
        timeout = nil
        if let receivedCode, !deliveredReceivedCode {
            deliveredReceivedCode = true
            onReceive(receivedCode)
        }
    }

    /// One progress value for the sheet and its effect.
    /// It never moves backwards.
    private func publishTransferProgress() {
        guard !finished else { return }
        transferStarted = true
        let progress = mode == .receive
            ? incomingProgress : outgoingProgress
        lastProgress = max(lastProgress, min(1, progress))
        state = .transferring(progress: lastProgress)
    }

    private func noteIncoming(_ data: Data) {
        if let expected = NearbySharePacket.expectedLength(data) {
            incomingProgress = max(
                incomingProgress,
                min(1, Double(data.count) / Double(expected)))
        }
        if let code = NearbySharePacket.decode(data) {
            incomingComplete = true
            incomingProgress = 1
            if receivedCode == nil {
                receivedCode = code
            }
        }
        publishTransferProgress()
    }
}

// MARK: - Sending (peripheral)

extension NearbyShareEngine: CBPeripheralManagerDelegate {
    nonisolated func peripheralManagerDidUpdateState(
        _ peripheral: CBPeripheralManager) {
        Task { @MainActor in
            switch peripheral.state {
            case .poweredOn:
                let characteristic = CBMutableCharacteristic(
                    type: Self.characteristicUUID,
                    properties: [.notify],
                    value: nil,
                    permissions: [.readable])
                self.characteristic = characteristic
                let service = CBMutableService(
                    type: Self.serviceUUID, primary: true)
                service.characteristics = [characteristic]
                peripheral.add(service)
            case .poweredOff:
                if !self.finished, !self.transferStarted {
                    self.state = .bluetoothOff
                }
            case .unauthorized:
                if !self.finished, !self.transferStarted {
                    self.state = .unauthorized
                }
            case .unsupported:
                if !self.finished, !self.transferStarted {
                    self.state = .unsupported
                }
            default:
                break
            }
        }
    }

    nonisolated func peripheralManager(
        _ peripheral: CBPeripheralManager,
        didAdd service: CBService, error: Error?) {
        Task { @MainActor in
            guard error == nil else { self.fail(); return }
            peripheral.startAdvertising([
                CBAdvertisementDataServiceUUIDsKey: [Self.serviceUUID],
                CBAdvertisementDataLocalNameKey:
                    NearbySharePacket.advertisementName,
            ])
            if !self.finished, !self.transferStarted,
               self.state == .idle || self.state == .waiting {
                self.state = .waiting
            }
        }
    }

    nonisolated func peripheralManager(
        _ peripheral: CBPeripheralManager,
        central: CBCentral,
        didSubscribeTo characteristic: CBCharacteristic) {
        Task { @MainActor in
            // The receiving iPhone connected by itself when
            // it was brought close. Start streaming at once.
            if self.outgoingTotal == 0 {
                guard let stream =
                        NearbySharePacket.stream(for: self.code)
                else { self.fail(); return }
                self.outgoing = stream
                self.outgoingOffset = 0
                self.outgoingTotal = stream.count
            }
            self.publishTransferProgress()
            UIImpactFeedbackGenerator(style: .medium)
                .impactOccurred()
            self.pumpOutgoing()
        }
    }

    nonisolated func peripheralManager(
        _ peripheral: CBPeripheralManager,
        central: CBCentral,
        didUnsubscribeFrom characteristic: CBCharacteristic) {
        Task { @MainActor in
            // The receiver disconnects once the whole packet
            // has arrived and passed its CRC check.
            if self.outgoingComplete {
                self.succeed()
                peripheral.stopAdvertising()
            }
        }
    }

    nonisolated func peripheralManagerIsReady(
        toUpdateSubscribers peripheral: CBPeripheralManager) {
        Task { @MainActor in self.pumpOutgoing() }
    }

    private func pumpOutgoing() {
        guard let peripheralManager, let characteristic,
              let central = characteristic.subscribedCentrals?.first
        else { return }
        let chunkSize = max(20, central.maximumUpdateValueLength)
        while outgoingOffset < outgoing.count {
            let end = min(outgoing.count, outgoingOffset + chunkSize)
            let chunk = outgoing.subdata(in: outgoingOffset..<end)
            guard peripheralManager.updateValue(
                chunk, for: characteristic,
                onSubscribedCentrals: [central]) else {
                // Transmit queue full; peripheralManagerIsReady
                // calls back here.
                return
            }
            outgoingOffset = end
            outgoingProgress = Double(outgoingOffset)
                / Double(max(1, outgoingTotal))
            publishTransferProgress()
        }
        if outgoingTotal > 0, outgoingOffset >= outgoingTotal {
            outgoingComplete = true
            outgoingProgress = 1
            publishTransferProgress()
        }
    }
}

// MARK: - Receiving (central)

extension NearbyShareEngine: CBCentralManagerDelegate,
    CBPeripheralDelegate {
    nonisolated func centralManager(
        _ central: CBCentralManager,
        willRestoreState dict: [String: Any]) {
        Task { @MainActor in
            // Relaunched by iOS for a Pudd1eShare event:
            // pick up any sender it was already connected
            // to, and let the powered-on state restart the
            // scan for the rest.
            let peripherals = dict[
                CBCentralManagerRestoredStatePeripheralsKey]
                as? [CBPeripheral] ?? []
            if let peripheral = peripherals.first {
                self.peer = peripheral
                peripheral.delegate = self
                if peripheral.state == .connected {
                    self.publishTransferProgress()
                    peripheral.discoverServices([Self.serviceUUID])
                }
            }
        }
    }

    nonisolated func centralManagerDidUpdateState(
        _ central: CBCentralManager) {
        Task { @MainActor in
            switch central.state {
            case .poweredOn:
                central.scanForPeripherals(
                    withServices: [Self.serviceUUID],
                    options: [
                        CBCentralManagerScanOptionAllowDuplicatesKey: true,
                    ])
                if !self.finished, !self.transferStarted,
                   self.state == .idle || self.state == .waiting {
                    self.state = .waiting
                }
            case .poweredOff:
                if !self.finished, !self.transferStarted {
                    self.state = .bluetoothOff
                }
            case .unauthorized:
                if !self.finished, !self.transferStarted {
                    self.state = .unauthorized
                }
            case .unsupported:
                if !self.finished, !self.transferStarted {
                    self.state = .unsupported
                }
            default:
                break
            }
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        Task { @MainActor in
            guard !self.finished, !self.transferStarted
            else { return }
            if case .connecting = self.state { return }
            if case .transferring = self.state { return }
            let rssi = RSSI.intValue
            // A reading of 127 means "not available".
            guard rssi < 0 else { return }
            // With several senders nearby, stay with the
            // closest one: only switch to another sender
            // that is clearly stronger, or when the current
            // one has not been seen for a while.
            let isSamePeer =
                self.peer?.identifier == peripheral.identifier
            if self.peer != nil, !isSamePeer,
               Date().timeIntervalSince(self.lastPeerSeen) < 4,
               rssi < self.lastPeerRSSI + 4 {
                return
            }
            if !isSamePeer {
                self.strongSamples = 0
                self.announcedFound = false
            }
            self.peer = peripheral
            self.lastPeerRSSI = rssi
            self.lastPeerSeen = Date()
            if !self.announcedFound {
                self.announcedFound = true
                UISelectionFeedbackGenerator().selectionChanged()
            }
            if rssi >= NearbySharePacket.proximityThreshold {
                self.strongSamples += 1
            } else {
                self.strongSamples = 0
            }
            if self.strongSamples
                >= NearbySharePacket.proximitySamples {
                // Brought close: connect and receive with
                // no press on this iPhone.
                self.connectNow()
            } else {
                self.state = .found(rssi: rssi)
            }
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didConnect peripheral: CBPeripheral) {
        Task { @MainActor in
            peripheral.delegate = self
            peripheral.discoverServices([Self.serviceUUID])
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didFailToConnect peripheral: CBPeripheral, error: Error?) {
        Task { @MainActor in self.fail() }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didDisconnectPeripheral peripheral: CBPeripheral,
        error: Error?) {
        Task { @MainActor in
            guard !self.finished else { return }
            if self.incomingComplete {
                self.succeed()
            } else {
                self.fail()
            }
        }
    }

    nonisolated func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverServices error: Error?) {
        Task { @MainActor in
            guard error == nil,
                  let service = peripheral.services?.first(
                    where: { $0.uuid == Self.serviceUUID })
            else { self.fail(); return }
            peripheral.discoverCharacteristics(
                [Self.characteristicUUID], for: service)
        }
    }

    nonisolated func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverCharacteristicsFor service: CBService,
        error: Error?) {
        Task { @MainActor in
            guard error == nil,
                  let characteristic = service.characteristics?.first(
                    where: { $0.uuid == Self.characteristicUUID })
            else { self.fail(); return }
            self.publishTransferProgress()
            UIImpactFeedbackGenerator(style: .medium)
                .impactOccurred()
            peripheral.setNotifyValue(true, for: characteristic)
        }
    }

    nonisolated func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateValueFor characteristic: CBCharacteristic,
        error: Error?) {
        Task { @MainActor in
            guard error == nil, let value = characteristic.value
            else { return }
            self.incoming.append(value)
            guard self.incoming.count
                    <= NearbySharePacket.headerSize
                        + NearbySharePacket.maxPayload
            else { self.fail(); return }
            self.noteIncoming(self.incoming)
            guard self.incomingComplete else { return }
            self.succeed()
            self.centralManager?
                .cancelPeripheralConnection(peripheral)
            self.centralManager?.stopScan()
        }
    }
}

// MARK: - Passive receiver

/// The receiving side of Pudd1eShare. It listens by itself
/// while the app is open, so the receiving iPhone only has
/// to be brought close: no button is pressed there. When a
/// sender comes close, the receiving screen opens by
/// itself; when the settings have arrived, restoration is
/// staged only after confirmation, as with every restore.
@MainActor
final class Pudd1eShareReceiver: ObservableObject {
    static let shared = Pudd1eShareReceiver()

    struct Presentation: Identifiable {
        enum State: Equatable {
            case connecting
            case transferring(Double)
            case received
            case failed
        }

        let id = UUID()
        var state: State
        var code: String?
    }

    @Published var presentation: Presentation?
    @Published private(set) var isListening = false
    /// A received code the user confirmed; the profiles
    /// screen consumes it and stages the restoration.
    @Published private(set) var pendingCodeToStage: String?

    private var engine: NearbyShareEngine?
    private var engineCancellable: AnyCancellable?
    private var restartTask: Task<Void, Never>?
    private var wantsListening = false
    private var pausedForSending = false

    private init() {}

    /// Starts listening. Without `requestAuthorization`,
    /// listening only starts when Bluetooth permission has
    /// already been granted, so opening the app never puts
    /// a permission prompt in front of the user. The
    /// profiles and settings code screen passes true:
    /// opening that screen is the context in which
    /// Pudd1eShare receiving is explained by the large
    /// Pudd1eShare frame on it.
    func start(requestAuthorization: Bool) {
        wantsListening = true
        guard !pausedForSending, engine == nil else { return }
        guard requestAuthorization
                || NearbyShareEngine.bluetoothAuthorized
        else { return }
        startEngine()
    }

    /// While this iPhone is the sender, it does not also
    /// listen for other senders.
    func pauseForSending() {
        pausedForSending = true
        restartTask?.cancel()
        restartTask = nil
        engineCancellable?.cancel()
        engineCancellable = nil
        engine?.stop()
        engine = nil
        isListening = false
        presentation = nil
    }

    func resumeAfterSending() {
        pausedForSending = false
        wantsListening = true
        start(requestAuthorization: false)
    }

    func confirmStage() {
        pendingCodeToStage = presentation?.code
        presentation = nil
        scheduleRestart(after: 2)
    }

    func cancel() {
        presentation = nil
        scheduleRestart(after: 3)
    }

    func consumePendingCode() -> String? {
        defer { pendingCodeToStage = nil }
        return pendingCodeToStage
    }

    private func startEngine() {
        restartTask?.cancel()
        restartTask = nil
        engineCancellable?.cancel()
        engine?.stop()
        let engine = NearbyShareEngine(
            mode: .receive, code: "", passive: true
        ) { [weak self] code in
            self?.received(code)
        }
        self.engine = engine
        engineCancellable = engine.$state.sink { [weak self] state in
            Task { @MainActor in self?.handle(state) }
        }
        isListening = true
        engine.start()
    }

    private func handle(_ state: NearbyShareEngine.State) {
        switch state {
        case .connecting:
            if presentation == nil {
                presentation = Presentation(state: .connecting)
            }
        case .transferring(let progress):
            if var current = presentation {
                if current.state != .received {
                    current.state = .transferring(progress)
                    presentation = current
                }
            } else {
                presentation = Presentation(
                    state: .transferring(progress))
            }
        case .done:
            if var current = presentation, current.code != nil {
                current.state = .received
                presentation = current
            }
        case .failed, .timedOut:
            if var current = presentation {
                current.state = .failed
                presentation = current
                scheduleRestart(after: 2.5, clearPresentation: true)
            } else {
                scheduleRestart(after: 2)
            }
        case .idle, .waiting, .found,
             .bluetoothOff, .unauthorized, .unsupported:
            // Listening quietly. Bluetooth being off or not
            // allowed is not announced on a screen the user
            // did not open; the engine picks up again when
            // the state changes.
            break
        }
    }

    private func received(_ code: String) {
        if var current = presentation {
            current.state = .received
            current.code = code
            presentation = current
        } else {
            presentation = Presentation(state: .received, code: code)
        }
    }

    private func scheduleRestart(
        after seconds: Double, clearPresentation: Bool = false) {
        restartTask?.cancel()
        restartTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, let self,
                  self.wantsListening, !self.pausedForSending
            else { return }
            if clearPresentation {
                self.presentation = nil
            }
            self.startEngine()
        }
    }
}

// MARK: - Shared large frame

/// The large, unmistakable frame both Pudd1eShare screens
/// put around the blue grains.
struct Pudd1eShareFrame<Content: View>: View {
    var isActive = false
    @ViewBuilder var content: Content

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    var body: some View {
        content
            .padding(12)
            .background(
                Color(uiColor: .secondarySystemGroupedBackground),
                in: RoundedRectangle(
                    cornerRadius: 32, style: .continuous))
            .overlay { border }
            .shadow(color: Color.blue.opacity(isActive ? 0.30 : 0.18),
                    radius: isActive ? 24 : 18, y: 6)
    }

    /// While settings move, light runs around the frame.
    @ViewBuilder
    private var border: some View {
        if isActive, !reduceMotion {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) {
                timeline in
                RoundedRectangle(
                    cornerRadius: 32, style: .continuous)
                    .strokeBorder(
                        AngularGradient(
                            colors: [
                                Color.blue.opacity(0.35),
                                Color.cyan,
                                Color.white.opacity(0.95),
                                Color.blue,
                                Color.blue.opacity(0.35),
                            ],
                            center: .center,
                            angle: .degrees(
                                timeline.date
                                    .timeIntervalSinceReferenceDate
                                    * 70)),
                        lineWidth: 3)
            }
            .allowsHitTesting(false)
        } else {
            RoundedRectangle(
                cornerRadius: 32, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.blue.opacity(0.85),
                            Color.cyan.opacity(0.55),
                            Color.blue.opacity(0.35),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing),
                    lineWidth: 2.5)
        }
    }
}

// MARK: - Sound

/// Pudd1eShare sounds, synthesized in the app so no audio
/// file is bundled. The sending iPhone hears a falling
/// sweep as the grains are sucked in; the receiving iPhone
/// hears a rising sweep as they stream in. Completion is a
/// bright arpeggio. The ambient audio session respects the
/// silent switch and mixes with other audio.
@MainActor
final class Pudd1eShareSoundPlayer {
    static let shared = Pudd1eShareSoundPlayer()

    enum Direction {
        case inward
        case outward
    }

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format = AVAudioFormat(
        standardFormatWithSampleRate: 44_100, channels: 1)!
    private var attached = false
    private var transferDirection: Direction?

    private init() {}

    func playConnect() {
        play(toneBuffer(notes: [
            (880, 0, 0.28, 0.20),
            (1318.5, 0.09, 0.36, 0.18),
        ], duration: 0.55))
    }

    func startTransfer(direction: Direction) {
        guard transferDirection != direction else { return }
        stopTransfer()
        guard prepare() else { return }
        transferDirection = direction
        player.scheduleBuffer(
            transferBuffer(direction: direction),
            at: nil, options: .loops)
        player.play()
    }

    func stopTransfer() {
        guard transferDirection != nil else { return }
        transferDirection = nil
        player.stop()
    }

    /// Stops whatever is playing, including a one-shot
    /// connection, completion or failure sound. The beta
    /// effect playback mode uses this for its stop button.
    func stop() {
        transferDirection = nil
        player.stop()
    }

    func playSuccess() {
        stopTransfer()
        play(toneBuffer(notes: [
            (1046.5, 0, 0.55, 0.20),
            (1318.5, 0.10, 0.55, 0.20),
            (1568, 0.20, 0.65, 0.20),
            (2093, 0.32, 0.80, 0.16),
        ], duration: 1.2))
    }

    func playFailure() {
        stopTransfer()
        play(toneBuffer(notes: [
            (329.6, 0, 0.42, 0.16),
            (246.9, 0.14, 0.50, 0.15),
        ], duration: 0.75))
    }

    private func prepare() -> Bool {
        if !attached {
            engine.attach(player)
            engine.connect(
                player, to: engine.mainMixerNode, format: format)
            player.volume = 0.6
            attached = true
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(
                .ambient, mode: .default,
                options: [.mixWithOthers])
            try session.setActive(true)
            if !engine.isRunning {
                try engine.start()
            }
            return true
        } catch {
            return false
        }
    }

    private func play(_ buffer: AVAudioPCMBuffer) {
        guard prepare() else { return }
        player.stop()
        player.scheduleBuffer(buffer)
        player.play()
    }

    private func makeBuffer(
        duration: Double,
        sample: (Double) -> Double) -> AVAudioPCMBuffer {
        let frameCount = AVAudioFrameCount(
            duration * format.sampleRate)
        let buffer = AVAudioPCMBuffer(
            pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount
        let channel = buffer.floatChannelData![0]
        for frame in 0..<Int(frameCount) {
            let time = Double(frame) / format.sampleRate
            channel[frame] = Float(
                min(1, max(-1, sample(time))))
        }
        return buffer
    }

    /// Sine notes with a soft harmonic and a smooth
    /// attack and decay, so nothing clicks.
    private func toneBuffer(
        notes: [(frequency: Double, start: Double,
                 duration: Double, amplitude: Double)],
        duration: Double) -> AVAudioPCMBuffer {
        makeBuffer(duration: duration) { time in
            var value = 0.0
            for note in notes {
                let local = time - note.start
                guard local >= 0, local < note.duration
                else { continue }
                let envelope = sin(
                    Double.pi * local / note.duration)
                let phase = 2 * Double.pi
                    * note.frequency * local
                value += note.amplitude * envelope * envelope
                    * (sin(phase) + 0.35 * sin(phase * 2)
                       + 0.12 * sin(phase * 3))
            }
            return value
        }
    }

    /// A looping sweep with filtered noise: falling and
    /// darkening while grains are sucked in, rising and
    /// brightening while they stream in. The envelope is
    /// zero at both ends, so the loop does not click.
    private func transferBuffer(
        direction: Direction) -> AVAudioPCMBuffer {
        let duration = 2.8
        var seed: UInt64 = 0x9E3779B97F4A7C15
        var filteredNoise = 0.0
        return makeBuffer(duration: duration) { time in
            let fraction = time / duration
            let envelope = pow(sin(Double.pi * fraction), 1.5)
            let startFrequency = direction == .inward
                ? 1500.0 : 520.0
            let endFrequency = direction == .inward
                ? 520.0 : 1500.0
            let sweepRate = (endFrequency - startFrequency)
                / duration
            let phase = 2 * Double.pi
                * (startFrequency * time
                   + 0.5 * sweepRate * time * time)
            seed = seed &* 6364136223846793005
                &+ 1442695040888963407
            let noise = Double((seed >> 33) % 200000) / 100000
                - 1
            let coefficient = direction == .inward
                ? 0.30 - 0.25 * fraction
                : 0.05 + 0.25 * fraction
            filteredNoise += coefficient * (noise - filteredNoise)
            return envelope * (0.10 * sin(phase)
                               + 0.16 * filteredNoise)
        }
    }
}

// MARK: - Sending sheet

struct Pudd1eShareSenderView: View {
    let code: String
    let particles: [ParticleCode.DisplayParticle]
    let onReceive: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var engine: NearbyShareEngine

    init(code: String,
         particles: [ParticleCode.DisplayParticle],
         onReceive: @escaping (String) -> Void) {
        self.code = code
        self.particles = particles
        self.onReceive = onReceive
        _engine = StateObject(wrappedValue: NearbyShareEngine(
            mode: .share, code: code, onReceive: onReceive))
    }

    private var title: String { "Pudd1eShare" }

    private var statusText: String {
        switch engine.state {
        case .idle, .waiting:
            return CL("相手のiPhoneを近づけてください。",
                      "Bring the other iPhone close.",
                      "请将对方的 iPhone 靠近。",
                      "Acerca el otro iPhone.")
        case .found:
            return CL("近くにあります。もっと近づけてください。",
                      "It is nearby. Bring it closer.",
                      "已在附近。请再靠近一些。",
                      "Está cerca. Acércalo más.")
        case .connecting:
            return CL("接続しています…", "Connecting…",
                      "正在连接…", "Conectando…")
        case .transferring:
            return CL("共有しています…", "Sharing…",
                      "正在共享…", "Compartiendo…")
        case .done:
            return CL("共有しました。", "Shared.",
                      "已共享。", "Compartido.")
        case .bluetoothOff:
            return CL("Bluetoothがオフです。オンにしてください。",
                      "Bluetooth is off. Turn it on.",
                      "蓝牙已关闭。请将其打开。",
                      "Bluetooth está desactivado. Actívalo.")
        case .unauthorized:
            return CL("Bluetoothの使用が許可されていません。設定で許可してください。",
                      "Bluetooth use is not allowed. Allow it in Settings.",
                      "未允许使用蓝牙。请在设置中允许。",
                      "No se permite usar Bluetooth. Permítelo en Ajustes.")
        case .unsupported:
            return CL("この端末では使えません。",
                      "Not available on this device.",
                      "此设备无法使用。",
                      "No está disponible en este dispositivo.")
        case .timedOut:
            return CL("時間が切れました。もう一度試してください。",
                      "Time ran out. Try again.",
                      "已超时。请重试。",
                      "Se acabó el tiempo. Inténtalo de nuevo.")
        case .failed:
            return CL("完了できませんでした。もう一度試してください。",
                      "Could not finish. Try again.",
                      "无法完成。请重试。",
                      "No se pudo terminar. Inténtalo de nuevo.")
        }
    }

    private var explanationText: String {
        CL("受け取る側は操作しません。Pudd1eを開いた相手のiPhoneを近づけるだけで、設定が自動で共有されます。",
           "The receiving side does nothing. Bring the other iPhone, with Pudd1e open, close and the settings are shared automatically.",
           "接收方无需操作。只要将打开 Pudd1e 的对方 iPhone 靠近，设置就会自动共享。",
           "Quien recibe no hace nada. Acerca el otro iPhone, con Pudd1e abierto, y los ajustes se comparten automáticamente.")
    }

    private var transferPhase: ParticleTransferPhase {
        switch engine.state {
        case .idle, .waiting, .bluetoothOff, .unauthorized,
             .unsupported, .timedOut, .failed:
            return .idle
        case .found(let rssi):
            let intensity = min(
                1, max(0.15,
                       Double(rssi + 85) / 30))
            return .gathering(intensity)
        case .connecting:
            return .gathering(0.85)
        case .transferring(let progress):
            return .transferring(progress)
        case .done:
            return .complete
        }
    }

    private var transferDirection: ParticleTransferDirection {
        // Sending: the grains are sucked into the centre.
        .inward
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Pudd1eShareFrame(
                    isActive: transferPhase != .idle) {
                    ParticleSphereView(
                        particles: particles, code: code,
                        transferPhase: transferPhase,
                        transferDirection: transferDirection)
                        .accessibilityLabel(CL(
                            "青い粒子の球",
                            "Sphere of blue particles",
                            "蓝色粒子球",
                            "Esfera de partículas azules"))
                }
                if case .transferring(let progress) = engine.state {
                    ProgressView(value: progress)
                        .progressViewStyle(.linear)
                }
                Text(statusText)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Text(explanationText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if engine.canConnectNow {
                    Button {
                        engine.connectNow()
                    } label: {
                        Label(CL("今すぐ接続", "Connect Now",
                                 "立即连接", "Conectar ahora"),
                              systemImage: "antenna.radiowaves.left.and.right")
                    }
                    .secondaryAction()
                }
                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(CL("閉じる", "Close", "关闭", "Cerrar")) {
                        dismiss()
                    }
                }
            }
            .onAppear {
                Pudd1eShareReceiver.shared.pauseForSending()
                engine.start()
            }
            .onDisappear {
                engine.stop()
                Pudd1eShareSoundPlayer.shared.stopTransfer()
                Pudd1eShareReceiver.shared.resumeAfterSending()
            }
            .onChange(of: engine.state) { oldState, newState in
                handleSound(from: oldState, to: newState)
                if newState == .done {
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + 1.4) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.large])
    }
    private func handleSound(
        from oldState: NearbyShareEngine.State,
        to newState: NearbyShareEngine.State) {
        let sound = Pudd1eShareSoundPlayer.shared
        switch newState {
        case .connecting:
            sound.playConnect()
        case .transferring:
            if case .transferring = oldState {
                break
            }
            sound.startTransfer(direction: .inward)
        case .done:
            sound.playSuccess()
        case .failed, .timedOut:
            sound.playFailure()
        case .idle, .waiting, .found, .bluetoothOff,
             .unauthorized, .unsupported:
            if case .transferring = oldState {
                sound.stopTransfer()
            }
        }
    }
}

// MARK: - Receiving sheet (opens by itself)

/// Shown automatically on the receiving iPhone when a
/// Pudd1eShare sender is brought close. The grains stream
/// in from the centre and settle into the sphere; the
/// settings themselves have already been received with no
/// press on this iPhone. Only staging the restoration
/// asks for confirmation.
struct Pudd1eShareReceiverView: View {
    @ObservedObject var receiver: Pudd1eShareReceiver
    let onStage: () -> Void

    private var presentationState:
        Pudd1eShareReceiver.Presentation.State {
        receiver.presentation?.state ?? .connecting
    }

    private var transferPhase: ParticleTransferPhase {
        switch presentationState {
        case .connecting:
            return .gathering(0.85)
        case .transferring(let progress):
            return .transferring(progress)
        case .received:
            return .complete
        case .failed:
            return .idle
        }
    }

    private var statusText: String {
        switch presentationState {
        case .connecting:
            return CL("近くのiPhoneと接続しています…",
                      "Connecting to the nearby iPhone…",
                      "正在连接附近的 iPhone…",
                      "Conectando con el iPhone cercano…")
        case .transferring:
            return CL("設定を受け取っています…",
                      "Receiving settings…",
                      "正在接收设置…",
                      "Recibiendo ajustes…")
        case .received:
            return CL("設定を受け取りました。",
                      "Settings received.",
                      "已收到设置。",
                      "Ajustes recibidos.")
        case .failed:
            return CL("受け取れませんでした。もう一度近づけてください。",
                      "Could not receive. Bring the iPhones close again.",
                      "无法接收。请再次将两台 iPhone 靠近。",
                      "No se pudo recibir. Acerca los iPhone otra vez.")
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Pudd1eShareFrame(
                    isActive: presentationState != .failed) {
                    ParticleSphereView(
                        particles: [], code: "",
                        transferPhase: transferPhase,
                        transferDirection: .outward)
                        .accessibilityLabel(CL(
                            "青い粒子の球",
                            "Sphere of blue particles",
                            "蓝色粒子球",
                            "Esfera de partículas azules"))
                }
                if case .transferring(let progress) =
                    presentationState {
                    ProgressView(value: progress)
                        .progressViewStyle(.linear)
                }
                Text(statusText)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if presentationState == .received {
                    Text(CL("復元は予約として積まれます。適用するまでは変わりません。",
                            "Restoration is staged and does not change anything until it is applied.",
                            "恢复只会暂存，在应用之前不会更改任何内容。",
                            "La restauración queda en espera y no cambia nada hasta aplicarla."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Button {
                        receiver.confirmStage()
                        onStage()
                    } label: {
                        Label(CL("復元を予約", "Stage Restoration",
                                 "暂存恢复", "Preparar restauración"),
                              systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .primaryAction()
                    .controlSize(.large)
                    .disabled(receiver.presentation?.code == nil)
                    Button(CL("キャンセル", "Cancel",
                              "取消", "Cancelar"),
                           role: .cancel) {
                        receiver.cancel()
                    }
                    .secondaryAction()
                } else if presentationState == .failed {
                    Button(CL("閉じる", "Close", "关闭", "Cerrar")) {
                        receiver.cancel()
                    }
                    .secondaryAction()
                }
                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle("Pudd1eShare")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                handleSound(to: presentationState)
            }
            .onChange(of: presentationState) { _, newState in
                handleSound(to: newState)
            }
            .onDisappear {
                Pudd1eShareSoundPlayer.shared.stopTransfer()
            }
        }
        .presentationDetents([.large])
    }

    private func handleSound(
        to state: Pudd1eShareReceiver.Presentation.State) {
        let sound = Pudd1eShareSoundPlayer.shared
        switch state {
        case .connecting:
            sound.playConnect()
        case .transferring:
            sound.startTransfer(direction: .outward)
        case .received:
            sound.playSuccess()
        case .failed:
            sound.playFailure()
        }
    }
}
