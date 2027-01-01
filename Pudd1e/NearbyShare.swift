// SPDX-License-Identifier: GPL-3.0-only
// Pudd1eShare — bring-two-iPhones-close sharing, Pudd1e's
// own mechanism. No Apple proximity feature is invoked.
//
// The sending side presses the Pudd1eShare button. That
// iPhone advertises a Pudd1e Bluetooth Low Energy service
// while the sending screen is open. The receiving side presses
// nothing: Pudd1e listens for that service by itself while
// the app is open (and, once Bluetooth permission has been
// granted, while it is in the background), watches the
// signal strength (RSSI), and when the iPhones are brought
// close enough that the signal stays strong it connects by
// itself and receives the unified settings code (preset
// state and profile values together, device identifiers
// already removed by the caller). The receiving screen then
// opens by itself over the whole display. Nothing is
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
    /// Set by stop(): Bluetooth callbacks already queued
    /// on the main actor must not revive a stopped
    /// engine, present a screen, or deliver settings.
    private var stopped = false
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
        stopped = false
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
        stopped = true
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
        guard mode == .receive, peer != nil, !finished, !stopped,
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
              let centralManager, !finished, !stopped else { return }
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
        guard !finished, !stopped else { return }
        state = .timedOut
        stop()
    }

    private func fail() {
        guard !finished, !stopped else { return }
        state = .failed
        stop()
    }

    private func succeed() {
        guard !finished, !stopped else { return }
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

    /// One progress value for the sending/receiving screen.
    /// It never moves backwards.
    private func publishTransferProgress() {
        guard !finished, !stopped else { return }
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
            guard !self.stopped else { return }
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
            guard !self.stopped else { return }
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
            guard !self.stopped else { return }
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
            guard !self.stopped else { return }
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
        Task { @MainActor in
            guard !self.stopped else { return }
            self.pumpOutgoing()
        }
    }

    private func pumpOutgoing() {
        guard !stopped, let peripheralManager, let characteristic,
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
            guard !self.stopped else { return }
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
            guard !self.stopped else { return }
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
            guard !self.stopped, !self.finished, !self.transferStarted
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
            guard !self.stopped else { return }
            peripheral.delegate = self
            peripheral.discoverServices([Self.serviceUUID])
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didFailToConnect peripheral: CBPeripheral, error: Error?) {
        Task { @MainActor in
            guard !self.stopped else { return }
            self.fail()
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didDisconnectPeripheral peripheral: CBPeripheral,
        error: Error?) {
        Task { @MainActor in
            guard !self.stopped, !self.finished else { return }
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
            guard !self.stopped, error == nil,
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
            guard !self.stopped, error == nil,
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
            guard !self.stopped, error == nil, let value = characteristic.value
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
    /// Bumped whenever listening stops or restarts, so
    /// state and received-code events already queued by
    /// a previous engine are dropped instead of opening
    /// the receiving screen after the fact.
    private var generation = 0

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
        generation += 1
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
        generation += 1
        pendingCodeToStage = presentation?.code
        presentation = nil
        scheduleRestart(after: 2)
    }

    func cancel() {
        generation += 1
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
        generation += 1
        let engineGeneration = generation
        let engine = NearbyShareEngine(
            mode: .receive, code: "", passive: true
        ) { [weak self] code in
            guard let self, self.generation == engineGeneration
            else { return }
            self.received(code)
        }
        self.engine = engine
        engineCancellable = engine.$state.sink { [weak self] state in
            Task { @MainActor in
                guard let self,
                      self.generation == engineGeneration
                else { return }
                self.handle(state)
            }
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

// MARK: - Sound

/// Pudd1eShare sounds, played from bundled sampled
/// sounds rather than synthesized tones: glass
/// chimes for connection, air moving inward or outward
/// with faint glass underneath while settings move, a
/// champagne flute with glass chimes on completion, and
/// a soft low thud on failure. The source sounds are
/// CC0; provenance is listed in the README credits and in
/// the app information screen. Transfer sounds loop from
/// files whose ends are crossfaded, and every start and
/// stop fades, so there are no clicks or seams. The
/// ambient audio session respects the silent switch and
/// mixes with other audio.
@MainActor
final class Pudd1eShareSoundPlayer {
    static let shared = Pudd1eShareSoundPlayer()

    enum Direction {
        case inward
        case outward
    }

    private enum Sound: String {
        case connect = "Pudd1eShareConnect"
        case inward = "Pudd1eShareInward"
        case outward = "Pudd1eShareOutward"
        case success = "Pudd1eShareSuccess"
        case failure = "Pudd1eShareFailure"

        var volume: Float {
            switch self {
            case .connect: return 0.72
            case .inward, .outward: return 0.58
            case .success: return 0.82
            case .failure: return 0.78
            }
        }
    }

    private var transferPlayer: AVAudioPlayer?
    private var oneShotPlayer: AVAudioPlayer?
    private var transferDirection: Direction?

    private init() {}

    func playConnect() {
        playOneShot(.connect)
    }

    func startTransfer(direction: Direction) {
        guard transferDirection != direction
                || transferPlayer?.isPlaying != true else {
            return
        }
        fadeOut(oneShotPlayer, duration: 0.25)
        oneShotPlayer = nil
        fadeOut(transferPlayer, duration: 0.18)
        transferPlayer = nil
        transferDirection = direction
        let sound: Sound = direction == .inward
            ? .inward : .outward
        guard prepareSession(),
              let player = loadPlayer(for: sound) else {
            transferDirection = nil
            return
        }
        player.numberOfLoops = -1
        player.volume = 0
        player.play()
        player.setVolume(sound.volume, fadeDuration: 0.35)
        transferPlayer = player
    }

    func stopTransfer() {
        guard transferDirection != nil
                || transferPlayer != nil else { return }
        transferDirection = nil
        fadeOut(transferPlayer, duration: 0.22)
        transferPlayer = nil
    }

    /// Stops whatever is playing, including a one-shot
    /// connection, completion or failure sound.
    func stop() {
        transferDirection = nil
        fadeOut(transferPlayer, duration: 0.12)
        fadeOut(oneShotPlayer, duration: 0.12)
        transferPlayer = nil
        oneShotPlayer = nil
    }

    func playSuccess() {
        stopTransfer()
        playOneShot(.success)
    }

    func playFailure() {
        stopTransfer()
        playOneShot(.failure)
    }

    private func playOneShot(_ sound: Sound) {
        fadeOut(oneShotPlayer, duration: 0.12)
        oneShotPlayer = nil
        guard prepareSession(),
              let player = loadPlayer(for: sound) else {
            return
        }
        player.numberOfLoops = 0
        player.volume = sound.volume
        player.play()
        oneShotPlayer = player
    }

    private func loadPlayer(for sound: Sound) -> AVAudioPlayer? {
        // XcodeGen may copy the Sounds folder flat into the
        // bundle or keep it as a subdirectory; accept both.
        let url = Bundle.main.url(
            forResource: sound.rawValue, withExtension: "m4a",
            subdirectory: "Sounds")
            ?? Bundle.main.url(
                forResource: sound.rawValue,
                withExtension: "m4a")
        guard let url,
              let player = try? AVAudioPlayer(contentsOf: url)
        else { return nil }
        player.prepareToPlay()
        return player
    }

    private func fadeOut(
        _ player: AVAudioPlayer?, duration: TimeInterval) {
        guard let player, player.isPlaying else { return }
        player.setVolume(0, fadeDuration: duration)
        Task { @MainActor in
            try? await Task.sleep(
                for: .milliseconds(Int(duration * 1000) + 30))
            player.stop()
            player.currentTime = 0
        }
    }

    private func prepareSession() -> Bool {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(
                .ambient, mode: .default,
                options: [.mixWithOthers])
            try session.setActive(true)
            return true
        } catch {
            return false
        }
    }
}

// MARK: - Sending and receiving screens

/// The Pudd1eShare emblem: a stock SF Symbol in a blue
/// tile, with quiet concentric rings while iPhones are
/// being brought close or settings are moving. Reduce
/// Motion stops the pulse.
struct Pudd1eShareEmblemView: View {
    let symbol: String
    let isActive: Bool
    var isComplete = false
    var isFailed = false

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    static func pulseIsActive(isActive: Bool,
                              reduceMotion: Bool) -> Bool {
        isActive && !reduceMotion
    }

    private var tileColors: [Color] {
        if isComplete {
            return [Color.green, Color.mint]
        }
        if isFailed {
            return [Color.orange, Color.red]
        }
        return [Color.blue, Color.cyan]
    }

    var body: some View {
        ZStack {
            ForEach([190.0, 158.0, 126.0], id: \.self) { size in
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.blue.opacity(0.28),
                                Color.cyan.opacity(0.10),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing),
                        lineWidth: 1.5)
                    .frame(width: size, height: size)
            }
            Image(systemName: symbol)
                .font(.system(size: 46, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 104, height: 104)
                .background(
                    LinearGradient(
                        colors: tileColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing),
                    in: RoundedRectangle(
                        cornerRadius: 30, style: .continuous))
                .shadow(color: Color.blue.opacity(0.22),
                        radius: 18, y: 8)
                .symbolEffect(
                    .pulse,
                    options: .repeating,
                    isActive: Self.pulseIsActive(
                        isActive: isActive,
                        reduceMotion: reduceMotion))
        }
        .frame(width: 210, height: 210)
        .accessibilityHidden(true)
    }
}

struct Pudd1eShareSenderView: View {
    let code: String
    /// Blue grains for the Developer Quick Start variant.
    /// The ordinary Pudd1eShare screen passes nil and keeps
    /// the plain emblem.
    let quickStartParticles: [ParticleCode.DisplayParticle]?
    let onReceive: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @StateObject private var engine: NearbyShareEngine
    @State private var previousBrightness: CGFloat?

    init(code: String,
         quickStartParticles: [ParticleCode.DisplayParticle]? = nil,
         onReceive: @escaping (String) -> Void) {
        self.code = code
        self.quickStartParticles = quickStartParticles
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
        CL(
            "受け取る側は操作しません。Pudd1eを開いた相手のiPhoneを近づけるだけで、設定が自動で共有されます。",
            "The receiving side does nothing. Bring the other iPhone, with Pudd1e open, close and the settings are shared automatically.",
            "接收方无需操作。只要将打开 Pudd1e 的对方 iPhone 靠近，设置就会自动共享。",
            "Quien recibe no hace nada. Acerca el otro iPhone, con Pudd1e abierto, y los ajustes se comparten automáticamente.")
    }

    private var emblemSymbol: String {
        switch engine.state {
        case .done:
            return "checkmark"
        case .bluetoothOff, .unsupported:
            return "iphone.slash"
        case .unauthorized:
            return "lock.fill"
        case .timedOut, .failed:
            return "exclamationmark.triangle.fill"
        case .idle, .waiting, .found, .connecting,
             .transferring:
            return "iphone.radiowaves.left.and.right"
        }
    }

    private var emblemIsActive: Bool {
        switch engine.state {
        case .idle, .waiting, .found, .connecting,
             .transferring:
            return true
        case .done, .bluetoothOff, .unauthorized,
             .unsupported, .timedOut, .failed:
            return false
        }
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

    var body: some View {
        NavigationStack {
            ZStack {
                if let quickStartParticles {
                    // Developer Quick Start: the grains keep
                    // turning in three dimensions while it
                    // waits, with the settings in the fine
                    // background pixels for the other
                    // iPhone's camera, and the round sphere
                    // is sucked in once settings move.
                    ParticleSphereView(
                        particles: quickStartParticles, code: code,
                        transferPhase: transferPhase,
                        transferDirection: .inward,
                        presentation: .roundEffect)
                        .accessibilityLabel(CL(
                            "青い粒子の球",
                            "Sphere of blue particles",
                            "蓝色粒子球",
                            "Esfera de partículas azules"))
                        .animation(
                            .easeInOut(duration: 0.38),
                            value: transferPhase)
                } else {
                    Color(.systemBackground)
                        .ignoresSafeArea()
                }
                VStack(spacing: 14) {
                    Spacer(minLength: 0)
                    if quickStartParticles == nil {
                        Pudd1eShareEmblemView(
                            symbol: emblemSymbol,
                            isActive: emblemIsActive,
                            isComplete: engine.state == .done,
                            isFailed: engine.state == .failed
                                || engine.state == .timedOut)
                    }
                    Spacer(minLength: 0)
                    VStack(spacing: 14) {
                        if case .transferring(let progress) =
                            engine.state {
                            ProgressView(value: progress)
                                .progressViewStyle(.linear)
                        }
                        Text(statusText)
                            .font(.headline)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false,
                                       vertical: true)
                        Text(explanationText)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false,
                                       vertical: true)
                        if engine.canConnectNow {
                            Button {
                                engine.connectNow()
                            } label: {
                                Label(
                                    CL("今すぐ接続", "Connect Now",
                                       "立即连接", "Conectar ahora"),
                                    systemImage:
                                        "antenna.radiowaves.left.and.right")
                            }
                            .secondaryAction()
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: 560)
                    .glassEffect(
                        .regular,
                        in: RoundedRectangle(
                            cornerRadius: 28, style: .continuous))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(CL("閉じる", "Close", "关闭", "Cerrar")) {
                        dismiss()
                    }
                }
            }
            .onAppear {
                Pudd1eShareReceiver.shared.pauseForSending()
                if quickStartParticles != nil {
                    if previousBrightness == nil {
                        previousBrightness = UIScreen.main.brightness
                    }
                    UIScreen.main.brightness = 1
                }
                UIApplication.shared.isIdleTimerDisabled = true
                engine.start()
            }
            .onDisappear {
                engine.stop()
                Pudd1eShareSoundPlayer.shared.stopTransfer()
                Pudd1eShareReceiver.shared.resumeAfterSending()
                if let previousBrightness {
                    UIScreen.main.brightness = previousBrightness
                    self.previousBrightness = nil
                }
                UIApplication.shared.isIdleTimerDisabled = false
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
        // The screen another iPhone reads is always in
        // light appearance. The ordinary emblem screen
        // follows the system appearance.
        .preferredColorScheme(
            quickStartParticles == nil ? nil : .light)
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


/// What a received code contains, shown on the
/// confirmation screen before anything is staged: the
/// presets it turns on, the profile name and how many
/// keys it changes, and whether caution items are
/// included. Decoding mirrors the restore entry in the
/// profiles and settings code screen (unified string,
/// unified JSON, profile JSON, and the older preset
/// list form); an unreadable code says so instead of
/// asking for a blind confirmation.
struct ReceivedSettingsSummary {
    var presetTitles: [String] = []
    var profileName: String?
    var changedKeyCount = 0
    var hasCaution = false
    var readable = false

    static func decode(_ code: String) -> ReceivedSettingsSummary {
        struct Payload: Decodable {
            var presets: [String]?
            var profile: Profile?
        }
        func summary(presets: [String]?,
                     profile: Profile?) -> ReceivedSettingsSummary {
            var result = ReceivedSettingsSummary()
            result.readable = presets != nil || profile != nil
            let ids = Set(presets ?? [])
            let on = Presets.all.filter { ids.contains($0.id) }
            result.presetTitles = on.map(\.title)
            result.hasCaution = on.contains { $0.caution }
            if let profile {
                let name = profile.name.trimmingCharacters(
                    in: .whitespacesAndNewlines)
                result.profileName = name.isEmpty ? nil : name
                result.changedKeyCount = profile.values.count
                let cautionKeys = Set(Presets.all
                    .filter { $0.caution }
                    .flatMap { $0.values.keys })
                if profile.values.keys.contains(where: {
                    Store.identityKeys.contains($0)
                        || cautionKeys.contains($0)
                }) {
                    result.hasCaution = true
                }
            }
            return result
        }
        let trimmed = code.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if let data = trimmed.data(using: .utf8),
           let payload = try? JSONDecoder().decode(
               Payload.self, from: data),
           payload.presets != nil || payload.profile != nil {
            return summary(presets: payload.presets,
                           profile: payload.profile)
        }
        if let data = trimmed.data(using: .utf8),
           let profile = try? JSONDecoder().decode(
               Profile.self, from: data) {
            return summary(presets: nil, profile: profile)
        }
        var text = trimmed
            .components(separatedBy: .whitespacesAndNewlines).joined()
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while text.count % 4 != 0 { text += "=" }
        let decoded: String?
        if trimmed.hasPrefix("pudd1e") || trimmed.hasPrefix("poth0le") {
            decoded = trimmed
        } else if let data = Data(base64Encoded: text) {
            decoded = String(data: data, encoding: .utf8)
        } else {
            decoded = nil
        }
        if let decoded, decoded.hasPrefix("pudd1e2:"),
           let data = String(decoded.dropFirst("pudd1e2:".count))
               .data(using: .utf8),
           let payload = try? JSONDecoder().decode(
               Payload.self, from: data) {
            return summary(presets: payload.presets,
                           profile: payload.profile)
        }
        if let decoded {
            for prefix in ["pudd1e1:", "poth0le1:"]
            where decoded.hasPrefix(prefix) {
                let ids = decoded.dropFirst(prefix.count)
                    .split(separator: ",").map(String.init)
                return summary(presets: ids, profile: nil)
            }
        }
        return ReceivedSettingsSummary()
    }

    /// Lines for the confirmation screen, in the selected
    /// language. Preset titles are already localized.
    var lines: [String] {
        guard readable else {
            return [CL("受け取った設定の内容を確認できませんでした。",
                       "The contents of the received settings could not be checked.",
                       "无法确认接收到的设置内容。",
                       "No se pudo comprobar el contenido de los ajustes recibidos.")]
        }
        var lines: [String] = []
        if presetTitles.isEmpty {
            lines.append(CL("オンになるプリセット：なし",
                            "Presets to turn on: none",
                            "将开启的预设：无",
                            "Preajustes que se activarán: ninguno"))
        } else {
            lines.append(CL("オンになるプリセット：\(presetTitles.joined(separator: "、"))",
                            "Presets to turn on: \(presetTitles.joined(separator: ", "))",
                            "将开启的预设：\(presetTitles.joined(separator: "、"))",
                            "Preajustes que se activarán: \(presetTitles.joined(separator: ", "))"))
        }
        if let profileName {
            lines.append(CL("プロファイル：\(profileName)",
                            "Profile: \(profileName)",
                            "配置文件：\(profileName)",
                            "Perfil: \(profileName)"))
        }
        lines.append(CL("変更されるキー：\(changedKeyCount) 件",
                        "Keys changed: \(changedKeyCount)",
                        "将更改的键：\(changedKeyCount) 个",
                        "Claves que cambiarán: \(changedKeyCount)"))
        if hasCaution {
            lines.append(CL("注意が必要な項目が含まれています。",
                            "Caution items are included.",
                            "包含需要注意的项目。",
                            "Se incluyen elementos que requieren precaución."))
        }
        return lines
    }
}

// MARK: - Receiving screen (opens by itself)

/// Shown automatically on the receiving iPhone when a
/// Pudd1eShare sender is brought close. The settings
/// themselves have already been received with no press on
/// this iPhone. Only staging the restoration asks for
/// confirmation.
struct Pudd1eShareReceiverView: View {
    @ObservedObject var receiver: Pudd1eShareReceiver
    let onStage: () -> Void

    private var presentationState:
        Pudd1eShareReceiver.Presentation.State {
        receiver.presentation?.state ?? .connecting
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

    private var emblemSymbol: String {
        switch presentationState {
        case .received:
            return "checkmark"
        case .failed:
            return "exclamationmark.triangle.fill"
        case .connecting, .transferring:
            return "iphone.radiowaves.left.and.right"
        }
    }

    private var isActive: Bool {
        switch presentationState {
        case .connecting, .transferring:
            return true
        case .received, .failed:
            return false
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // The automatically opening receiving
                // screen is an ordinary screen, so it
                // always uses the plain emblem. The
                // blue-grain receiving effect is shown
                // only in Developer > Effect Playback.
                Color(.systemBackground)
                    .ignoresSafeArea()
                VStack(spacing: 14) {
                    Spacer(minLength: 0)
                    Pudd1eShareEmblemView(
                        symbol: emblemSymbol,
                        isActive: isActive,
                        isComplete: presentationState == .received,
                        isFailed: presentationState == .failed)
                    Spacer(minLength: 0)
                    VStack(spacing: 14) {
                        if case .transferring(let progress) =
                            presentationState {
                            ProgressView(value: progress)
                                .progressViewStyle(.linear)
                        }
                        Text(statusText)
                            .font(.headline)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false,
                                       vertical: true)
                        if presentationState == .received {
                            if let code = receiver.presentation?.code {
                                // Many preset names must not
                                // push the buttons off screen.
                                ScrollView {
                                    VStack(alignment: .leading,
                                           spacing: 4) {
                                        ForEach(ReceivedSettingsSummary
                                                    .decode(code).lines,
                                                id: \.self) { line in
                                            Text(line)
                                                .font(.footnote)
                                                .foregroundStyle(.secondary)
                                                .fixedSize(
                                                    horizontal: false,
                                                    vertical: true)
                                        }
                                    }
                                    .frame(maxWidth: .infinity,
                                           alignment: .leading)
                                }
                                .frame(maxHeight: 180)
                            }
                            Text(CL("復元は予約として積まれます。適用するまでは変わりません。",
                                    "Restoration is staged and does not change anything until it is applied.",
                                    "恢复只会暂存，在应用之前不会更改任何内容。",
                                    "La restauración queda en espera y no cambia nada hasta aplicarla."))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false,
                                           vertical: true)
                            Button {
                                receiver.confirmStage()
                                onStage()
                            } label: {
                                Label(
                                    CL("復元を予約",
                                       "Stage Restoration",
                                       "暂存恢复",
                                       "Preparar restauración"),
                                    systemImage:
                                        "checkmark.circle.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .primaryAction()
                            .controlSize(.large)
                            .disabled(
                                receiver.presentation?.code == nil)
                            Button(CL("キャンセル", "Cancel",
                                      "取消", "Cancelar"),
                                   role: .cancel) {
                                receiver.cancel()
                            }
                            .secondaryAction()
                        } else if presentationState == .failed {
                            Button(CL("閉じる", "Close",
                                      "关闭", "Cerrar")) {
                                receiver.cancel()
                            }
                            .secondaryAction()
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: 560)
                    .glassEffect(
                        .regular,
                        in: RoundedRectangle(
                            cornerRadius: 28, style: .continuous))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .navigationTitle("Pudd1eShare")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                // The receiving screen cannot be swiped
                // away like the old sheet, so closing
                // stays available while it connects or moves
                // settings. Received settings still stage
                // only after the confirmation below.
                if presentationState != .received {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(CL("閉じる", "Close",
                                  "关闭", "Cerrar")) {
                            receiver.cancel()
                        }
                    }
                }
            }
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
