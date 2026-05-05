import Foundation
import Combine
import CoreLocation

@MainActor
class RunSession: ObservableObject {
    let locationManager: LocationManager
    let heartRateManager: HeartRateManager
    let cadenceManager: CadenceManager
    let appSettings: AppSettings

    // MARK: - Published state

    @Published var runState: RunState = .idle
    @Published var elapsedTime: TimeInterval = 0
    @Published var currentSplitElapsed: Double = 0  // distance since last auto-split (meters)
    @Published var completedSplits: [SplitRecord] = []
    @Published var completedLaps: [LapRecord] = []
    @Published private(set) var lastCompletedRun: RunRecord?

    var isRunActive: Bool { runState == .running || runState == .paused }

    // MARK: - Private run state

    private var runStartDate: Date?
    private var pauseStartDate: Date?
    private var totalPausedTime: TimeInterval = 0

    private var currentLapNumber: Int = 1
    private var currentSplitNumber: Int = 0
    private var splitThreshold: Double = 0         // meters per split interval

    private var lapStartDate: Date?
    private var lapStartDistance: Double = 0

    private var splitStartTime: TimeInterval = 0   // elapsed time at start of current split
    private var splitStartDistance: Double = 0     // total distance at start of current split

    // Accumulation buffers — reset per split / per lap
    private var splitHRBuffer: [Int] = []
    private var splitCadenceBuffer: [Double] = []
    private var lapHRBuffer: [Int] = []
    private var lapCadenceBuffer: [Double] = []

    // Full-run accumulators
    private var allHRReadings: [HRReading] = []
    private var allLocationPoints: [CLLocation] = []

    private var runType: RunType = .normal

    // MARK: - Timer + subscriptions

    private var timerCancellable: AnyCancellable?
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Init

    init(locationManager: LocationManager, heartRateManager: HeartRateManager,
         cadenceManager: CadenceManager, appSettings: AppSettings) {
        self.locationManager = locationManager
        self.heartRateManager = heartRateManager
        self.cadenceManager = cadenceManager
        self.appSettings = appSettings
    }

    // Must be called after init because setupSubscriptions captures self (MainActor)
    func setup() {
        setupSubscriptions()
    }

    private func setupSubscriptions() {
        // Collect HR readings while running
        heartRateManager.$heartRate
            .filter { [weak self] _ in self?.runState == .running }
            .filter { $0 > 0 }
            .sink { [weak self] hr in
                guard let self else { return }
                let reading = HRReading(heartRate: hr, timestamp: Date(),
                                        rrIntervals: self.heartRateManager.rrIntervals.isEmpty
                                            ? nil : self.heartRateManager.rrIntervals)
                self.allHRReadings.append(reading)
                self.splitHRBuffer.append(hr)
                self.lapHRBuffer.append(hr)
            }
            .store(in: &cancellables)

        // Collect cadence while running
        cadenceManager.$currentCadenceSPM
            .filter { [weak self] _ in self?.runState == .running }
            .filter { $0 > 0 }
            .sink { [weak self] spm in
                self?.splitCadenceBuffer.append(spm)
                self?.lapCadenceBuffer.append(spm)
            }
            .store(in: &cancellables)

        // Location points and auto-split check while running
        locationManager.$locationPoints
            .filter { [weak self] _ in self?.runState == .running }
            .sink { [weak self] points in
                guard let self, let latest = points.last else { return }
                self.allLocationPoints.append(latest)
                self.checkAutoSplit()
            }
            .store(in: &cancellables)
    }

    // MARK: - State machine

    func startRun(type: RunType = .normal) {
        guard runState == .idle else { return }
        runType = type
        let now = Date()
        runStartDate = now
        lapStartDate = now
        splitThreshold = appSettings.splitDistance
        elapsedTime = 0
        totalPausedTime = 0
        currentLapNumber = 1
        currentSplitNumber = 0
        lapStartDistance = 0
        splitStartDistance = 0
        splitStartTime = 0
        currentSplitElapsed = 0
        completedSplits = []
        completedLaps = []
        allHRReadings = []
        allLocationPoints = []
        splitHRBuffer = []
        splitCadenceBuffer = []
        lapHRBuffer = []
        lapCadenceBuffer = []

        locationManager.startTracking()
        cadenceManager.startUpdates()

        runState = .running
        startTimer()
    }

    func pauseRun() {
        guard runState == .running else { return }
        pauseStartDate = Date()
        runState = .paused
        stopTimer()
    }

    func resumeRun() {
        guard runState == .paused else { return }
        if let ps = pauseStartDate {
            totalPausedTime += Date().timeIntervalSince(ps)
        }
        pauseStartDate = nil
        runState = .running
        startTimer()
    }

    func recordLap() {
        guard runState == .paused || runState == .running else { return }
        let now = Date()
        let lapDist = locationManager.totalDistance - lapStartDistance
        let lapDuration = elapsedTime - completedLaps.reduce(0) { $0 + $1.duration }

        let avgHR: Double? = lapHRBuffer.isEmpty ? nil
            : Double(lapHRBuffer.reduce(0, +)) / Double(lapHRBuffer.count)
        let avgPace: Double = lapDist > 0 ? lapDuration / (lapDist / 1609.344) : 0
        let avgCadence: Double? = lapCadenceBuffer.isEmpty ? nil
            : lapCadenceBuffer.reduce(0, +) / Double(lapCadenceBuffer.count)

        let lap = LapRecord(
            lapNumber: currentLapNumber,
            startTime: lapStartDate ?? now,
            endTime: now,
            distance: lapDist,
            duration: lapDuration,
            avgHeartRate: avgHR,
            avgPace: avgPace,
            avgCadence: avgCadence
        )
        completedLaps.append(lap)

        currentLapNumber += 1
        lapStartDate = now
        lapStartDistance = locationManager.totalDistance
        lapHRBuffer = []
        lapCadenceBuffer = []
        // State unchanged — stays .paused or .running
    }

    func stopRun() -> RunRecord {
        guard runState == .paused else {
            assertionFailure("stopRun called from invalid state \(runState)")
            return buildRunRecord()
        }
        locationManager.stopTracking()
        cadenceManager.stopUpdates()
        stopTimer()
        runState = .completed

        let record = buildRunRecord()
        lastCompletedRun = record
        return record
    }

    func resetForNewRun() {
        runState = .idle
        elapsedTime = 0
        completedSplits = []
        completedLaps = []
        currentSplitElapsed = 0
    }

    // MARK: - Auto-split

    private func checkAutoSplit() {
        guard splitThreshold > 0 else { return }
        let totalDist = locationManager.totalDistance

        while totalDist >= Double(currentSplitNumber + 1) * splitThreshold {
            let splitDist = splitThreshold
            let splitDuration = elapsedTime - splitStartTime

            let avgHR: Double? = splitHRBuffer.isEmpty ? nil
                : Double(splitHRBuffer.reduce(0, +)) / Double(splitHRBuffer.count)
            let avgPace: Double = splitDist > 0 ? splitDuration / (splitDist / 1609.344) : 0
            let avgCadence: Double? = splitCadenceBuffer.isEmpty ? nil
                : splitCadenceBuffer.reduce(0, +) / Double(splitCadenceBuffer.count)

            let split = SplitRecord(
                splitNumber: currentSplitNumber + 1,
                distance: splitDist,
                duration: splitDuration,
                avgHeartRate: avgHR,
                avgPace: avgPace,
                avgCadence: avgCadence,
                triggerType: .auto
            )
            completedSplits.append(split)

            currentSplitNumber += 1
            splitStartTime = elapsedTime
            splitStartDistance = Double(currentSplitNumber) * splitThreshold
            splitHRBuffer = []
            splitCadenceBuffer = []
        }

        currentSplitElapsed = totalDist - (Double(currentSplitNumber) * splitThreshold)
    }

    // MARK: - Timer

    private func startTimer() {
        timerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self, let start = self.runStartDate else { return }
                self.elapsedTime = Date().timeIntervalSince(start) - self.totalPausedTime
            }
    }

    private func stopTimer() {
        timerCancellable?.cancel()
        timerCancellable = nil
    }

    // MARK: - Build final RunRecord

    private func buildRunRecord() -> RunRecord {
        let allHR = allHRReadings.map { $0.heartRate }
        let avgHR: Double? = allHR.isEmpty ? nil
            : Double(allHR.reduce(0, +)) / Double(allHR.count)

        let dist = locationManager.totalDistance
        let avgPace: Double? = dist > 0 ? elapsedTime / (dist / 1609.344) : nil

        let locationPoints = allLocationPoints.map { loc in
            LocationPoint(
                latitude: loc.coordinate.latitude,
                longitude: loc.coordinate.longitude,
                altitude: loc.altitude,
                timestamp: loc.timestamp,
                speed: loc.speed
            )
        }

        let driftResult: HRDriftResult? = runType == .hrDriftTest
            ? computeHRDrift(readings: allHRReadings, start: runStartDate ?? Date(), end: Date())
            : nil

        return RunRecord(
            startDate: runStartDate ?? Date(),
            endDate: Date(),
            totalDistance: dist,
            totalDuration: elapsedTime,
            avgHeartRate: avgHR,
            avgPace: avgPace,
            avgCadence: nil,  // cadence averaged live; omit post-run for simplicity
            calories: nil,    // HealthKit computes calories
            runType: runType,
            splitDistance: splitThreshold,
            locationPoints: locationPoints,
            heartRateReadings: allHRReadings,
            splits: completedSplits,
            laps: completedLaps,
            hrDriftResult: driftResult
        )
    }
}

// MARK: - HR Drift Calculation

func computeHRDrift(readings: [HRReading], start: Date, end: Date) -> HRDriftResult {
    let halfPoint = start.addingTimeInterval(end.timeIntervalSince(start) / 2)
    let firstHalf  = readings.filter { $0.timestamp < halfPoint }.map { Double($0.heartRate) }
    let secondHalf = readings.filter { $0.timestamp >= halfPoint }.map { Double($0.heartRate) }

    let avgFirst  = firstHalf.isEmpty  ? 0 : firstHalf.reduce(0, +)  / Double(firstHalf.count)
    let avgSecond = secondHalf.isEmpty ? 0 : secondHalf.reduce(0, +) / Double(secondHalf.count)
    let drift     = avgFirst > 0 ? ((avgSecond - avgFirst) / avgFirst) * 100 : 0
    let below     = drift < 5.0

    return HRDriftResult(
        firstHalfAvgHR: avgFirst,
        secondHalfAvgHR: avgSecond,
        driftPercentage: drift,
        estimatedAeT: below ? avgFirst : nil,
        belowThreshold: below
    )
}
