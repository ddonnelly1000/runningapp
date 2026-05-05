import SwiftUI
import SwiftData

@main
struct RunningAppApp: App {
    // Construct shared instances manually so RunSession can receive them by reference
    private let appSettings     = AppSettings()
    private let locationManager = LocationManager()
    private let heartRateManager = HeartRateManager()
    private let cadenceManager  = CadenceManager()
    private let healthKitManager = HealthKitManager()
    private let dataStore       = DataStore()
    private let runSession: RunSession

    init() {
        let session = RunSession(
            locationManager: locationManager,
            heartRateManager: heartRateManager,
            cadenceManager: cadenceManager,
            appSettings: appSettings
        )
        runSession = session
        // setup() must be called after @MainActor init completes
        Task { @MainActor in session.setup() }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(dataStore.container)
                .environmentObject(appSettings)
                .environmentObject(locationManager)
                .environmentObject(heartRateManager)
                .environmentObject(cadenceManager)
                .environmentObject(healthKitManager)
                .environmentObject(runSession)
                .environmentObject(dataStore)
                .onAppear {
                    healthKitManager.requestAuthorization()
                    locationManager.requestPermission()
                }
        }
    }
}
