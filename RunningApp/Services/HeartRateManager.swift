import CoreBluetooth
import Combine

class HeartRateManager: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {

    // Standard GATT Heart Rate Service / Measurement Characteristic
    private let heartRateServiceUUID  = CBUUID(string: "180D")
    private let hrMeasurementCharUUID = CBUUID(string: "2A37")

    private var centralManager: CBCentralManager!
    private var peripheral: CBPeripheral?

    @Published var connectionState: ConnectionState = .disconnected
    @Published var heartRate: Int = 0
    @Published var rrIntervals: [Double] = []  // milliseconds
    @Published var isScanning: Bool = false

    enum ConnectionState {
        case disconnected, scanning, connecting, connected

        var displayName: String {
            switch self {
            case .disconnected: return "Disconnected"
            case .scanning:     return "Scanning…"
            case .connecting:   return "Connecting…"
            case .connected:    return "Connected"
            }
        }

        var isConnected: Bool { self == .connected }
    }

    override init() {
        super.init()
        centralManager = CBCentralManager(
            delegate: self,
            queue: DispatchQueue.global(qos: .userInitiated),
            options: [CBCentralManagerOptionRestoreIdentifierKey: "RunningAppHRManager"]
        )
    }

    func startScanning() {
        guard centralManager.state == .poweredOn else { return }
        DispatchQueue.main.async { self.isScanning = true; self.connectionState = .scanning }
        centralManager.scanForPeripherals(
            withServices: [heartRateServiceUUID],
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
        )
    }

    func forgetDevice() {
        UserDefaults.standard.removeObject(forKey: "polarPeripheralUUID")
        if let p = peripheral {
            centralManager.cancelPeripheralConnection(p)
        }
        peripheral = nil
        DispatchQueue.main.async { self.connectionState = .disconnected; self.heartRate = 0 }
    }

    // MARK: - CBCentralManagerDelegate

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central.state == .poweredOn else { return }
        // Try to reconnect to a previously known peripheral
        if let uuidString = UserDefaults.standard.string(forKey: "polarPeripheralUUID"),
           let uuid = UUID(uuidString: uuidString),
           let known = central.retrievePeripherals(withIdentifiers: [uuid]).first {
            connect(to: known)
        } else {
            startScanning()
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        // Polar H10 broadcasts "Polar H10" in its local name
        let name = peripheral.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? "")
        guard name.contains("Polar H10") else { return }
        central.stopScan()
        DispatchQueue.main.async { self.isScanning = false }
        connect(to: peripheral)
    }

    private func connect(to peripheral: CBPeripheral) {
        self.peripheral = peripheral
        peripheral.delegate = self
        DispatchQueue.main.async { self.connectionState = .connecting }
        centralManager.connect(peripheral, options: nil)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        DispatchQueue.main.async { self.connectionState = .connected }
        UserDefaults.standard.set(peripheral.identifier.uuidString, forKey: "polarPeripheralUUID")
        peripheral.discoverServices([heartRateServiceUUID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        DispatchQueue.main.async { self.connectionState = .disconnected }
        // Retry after a brief delay
        DispatchQueue.global().asyncAfter(deadline: .now() + 2) {
            self.centralManager.connect(peripheral, options: nil)
        }
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        DispatchQueue.main.async { self.connectionState = .disconnected; self.heartRate = 0 }
        // Auto-reconnect
        centralManager.connect(peripheral, options: nil)
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
        if let peripherals = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral],
           let p = peripherals.first {
            self.peripheral = p
            p.delegate = self
        }
    }

    // MARK: - CBPeripheralDelegate

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let services = peripheral.services else { return }
        for service in services where service.uuid == heartRateServiceUUID {
            peripheral.discoverCharacteristics([hrMeasurementCharUUID], for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let chars = service.characteristics else { return }
        for char in chars where char.uuid == hrMeasurementCharUUID {
            peripheral.setNotifyValue(true, for: char)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard characteristic.uuid == hrMeasurementCharUUID,
              let data = characteristic.value else { return }
        parseHRMeasurement(data)
    }

    // MARK: - GATT HR Measurement parsing (spec: Bluetooth SIG 0x2A37)

    private func parseHRMeasurement(_ data: Data) {
        guard data.count >= 2 else { return }
        var index = 0

        let flags = data[index]; index += 1
        let hrIsUInt16 = (flags & 0x01) != 0
        let hasEnergyExpended = (flags & 0x08) != 0
        let hasRRIntervals = (flags & 0x10) != 0

        let hr: Int
        if hrIsUInt16 {
            guard data.count > index + 1 else { return }
            hr = Int(UInt16(data[index]) | (UInt16(data[index + 1]) << 8))
            index += 2
        } else {
            hr = Int(data[index])
            index += 1
        }

        // Skip energy expended field if present (2 bytes)
        if hasEnergyExpended { index += 2 }

        var rr: [Double] = []
        if hasRRIntervals {
            while index + 1 < data.count {
                let raw = UInt16(data[index]) | (UInt16(data[index + 1]) << 8)
                // RR interval is in 1/1024 second units; convert to milliseconds
                rr.append(Double(raw) / 1024.0 * 1000.0)
                index += 2
            }
        }

        DispatchQueue.main.async {
            self.heartRate = hr
            self.rrIntervals = rr
        }
    }
}
