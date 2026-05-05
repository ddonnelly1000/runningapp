import CoreMotion
import Combine

class CadenceManager: ObservableObject {
    private let pedometer = CMPedometer()

    @Published var currentCadenceSPM: Double = 0
    let isAvailable: Bool = CMPedometer.isCadenceAvailable()

    func startUpdates() {
        guard isAvailable else { return }
        pedometer.startUpdates(from: Date()) { [weak self] data, error in
            guard let data = data, error == nil else { return }
            DispatchQueue.main.async {
                // currentCadence is steps/second; multiply by 60 for steps/minute (SPM)
                self?.currentCadenceSPM = (data.currentCadence?.doubleValue ?? 0) * 60
            }
        }
    }

    func stopUpdates() {
        pedometer.stopUpdates()
        DispatchQueue.main.async { self.currentCadenceSPM = 0 }
    }
}
