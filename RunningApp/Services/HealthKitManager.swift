import HealthKit
import CoreLocation

class HealthKitManager: ObservableObject {
    private let store = HKHealthStore()

    @Published var isAuthorized = false

    private let writeTypes: Set<HKSampleType> = [
        HKWorkoutType.workoutType(),
        HKQuantityType(.heartRate),
        HKQuantityType(.distanceWalkingRunning),
        HKQuantityType(.activeEnergyBurned)
    ]

    func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        store.requestAuthorization(toShare: writeTypes, read: []) { [weak self] success, _ in
            DispatchQueue.main.async { self?.isAuthorized = success }
        }
    }

    func saveRun(_ run: RunRecord, hrReadings: [HRReading], routeLocations: [CLLocation]) {
        guard HKHealthStore.isHealthDataAvailable() else { return }

        let start = run.startDate
        let end   = run.endDate ?? Date()

        let config = HKWorkoutConfiguration()
        config.activityType = .running
        config.locationType = .outdoor

        let builder = HKWorkoutBuilder(healthStore: store, configuration: config, device: .local())

        builder.beginCollection(withStart: start) { success, error in
            guard success else { return }

            var samples: [HKSample] = []

            // Heart rate samples
            let hrUnit = HKUnit.count().unitDivided(by: .minute())
            let hrSamples: [HKQuantitySample] = hrReadings.map { reading in
                HKQuantitySample(
                    type: HKQuantityType(.heartRate),
                    quantity: HKQuantity(unit: hrUnit, doubleValue: Double(reading.heartRate)),
                    start: reading.timestamp,
                    end: reading.timestamp
                )
            }
            samples.append(contentsOf: hrSamples)

            // Distance sample
            samples.append(HKQuantitySample(
                type: HKQuantityType(.distanceWalkingRunning),
                quantity: HKQuantity(unit: .meter(), doubleValue: run.totalDistance),
                start: start,
                end: end
            ))

            // Calories sample
            if let kcal = run.calories {
                samples.append(HKQuantitySample(
                    type: HKQuantityType(.activeEnergyBurned),
                    quantity: HKQuantity(unit: .kilocalorie(), doubleValue: kcal),
                    start: start,
                    end: end
                ))
            }

            builder.add(samples) { _, _ in
                builder.endCollection(withEnd: end) { _, _ in
                    builder.finishWorkout { workout, _ in
                        guard let workout = workout, !routeLocations.isEmpty else { return }
                        self.attachRoute(to: workout, locations: routeLocations)
                    }
                }
            }
        }
    }

    private func attachRoute(to workout: HKWorkout, locations: [CLLocation]) {
        let routeBuilder = HKWorkoutRouteBuilder(healthStore: store, device: .local())
        // HKWorkoutRouteBuilder requires locations with non-negative speed
        let validLocations = locations.map { loc -> CLLocation in
            guard loc.speed >= 0 else {
                return CLLocation(
                    coordinate: loc.coordinate, altitude: loc.altitude,
                    horizontalAccuracy: loc.horizontalAccuracy,
                    verticalAccuracy: loc.verticalAccuracy,
                    course: loc.course, speed: 0, timestamp: loc.timestamp
                )
            }
            return loc
        }
        routeBuilder.insertRouteData(validLocations) { success, _ in
            guard success else { return }
            routeBuilder.finishRoute(with: workout, metadata: nil) { _, _ in }
        }
    }
}
