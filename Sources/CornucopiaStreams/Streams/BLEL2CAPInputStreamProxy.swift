//
//  Cornucopia – (C) Dr. Lauer Information Technology
//
#if canImport(CoreBluetooth)
import CoreBluetooth
import CornucopiaCore

private let logger = Cornucopia.Core.Logger()

/// This is a ``ProxyInputStream`` for a BLE L2CAP connection.
/// Its solely purpose is to keep the connection alive by holding
/// references to the ``CBCentralManager``, the ``CBPeripheral``, and the ``CBL2CAPChannel``.
final class BLEL2CAPInputStreamProxy: ProxyInputStream {

    let manager: CBCentralManager
    let peripheral: CBPeripheral
    let channel: CBL2CAPChannel
    private let disconnectionLock = NSLock()
    private var didRequestDisconnection = false

    init?(manager: CBCentralManager, peripheral: CBPeripheral, channel: CBL2CAPChannel) {
        guard let inputStream = channel.inputStream else { return nil }
        self.manager = manager
        self.peripheral = peripheral
        self.channel = channel
        super.init(proxying: inputStream)
    }

    override func close() {
        super.close()
        disconnect()
        CC_removeMeta()
    }

    private func disconnect() {
        let shouldDisconnect = disconnectionLock.withLock {
            guard !didRequestDisconnection else { return false }
            didRequestDisconnection = true
            return true
        }
        guard shouldDisconnect else { return }
        // The central manager is created on the main queue; close may run on an I/O thread.
        let manager = manager
        let peripheral = peripheral
        DispatchQueue.main.async { manager.cancelPeripheralConnection(peripheral) }
    }

    deinit {
        disconnect()
        CC_removeMeta()
        logger.debug("BLE L2CAP input stream destroyed")
    }
}
#endif
