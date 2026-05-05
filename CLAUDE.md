# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Run

This is an iOS app. No Xcode project file (`.xcodeproj`) or `Package.swift` is included in the repo — source files only. To build and run, open or create an Xcode project targeting iOS 17+, add all files under `RunningApp/`, and configure the following capabilities:
- Location (always + when-in-use)
- HealthKit (read/write: workouts, heart rate, distance, active energy)
- CoreBluetooth background mode
- CoreMotion

There are no automated tests and no external package dependencies.

## Architecture

**Pattern**: SwiftUI + SwiftData, MVVM-adjacent using `ObservableObject` services injected as `@EnvironmentObject`.

`RunningAppApp.swift` constructs all shared service instances and injects them at the root. Views reach services via `@EnvironmentObject`.

### Service Layer (`Services/`)

| Service | Responsibility |
|---|---|
| `RunSession` | Central run orchestrator (`@MainActor`). Owns the state machine (`idle → running → paused → completed`), subscribes to location/HR/cadence streams, computes aggregates, handles auto-splits and manual laps, triggers HealthKit save on completion. |
| `LocationManager` | CLLocationManager wrapper. 5m distance filter, 20m accuracy gate, 50 m/s speed-sanity guard. |
| `HeartRateManager` | CoreBluetooth connection to Polar H10 (GATT 180D / 2A37). Auto-reconnects to last known device. Publishes HR and RR intervals. |
| `CadenceManager` | CMPedometer → steps/minute (SPM). |
| `HealthKitManager` | Saves completed `RunRecord` as `HKWorkout` with HR samples and route. |
| `DataStore` | SwiftData `ModelContainer` — insert/delete `RunRecord`. |
| `AppSettings` | `UserDefaults`-backed preferences (distance unit, default split distance). |

### Data Models (`Models/`) — SwiftData

- **`RunRecord`**: root entity — timestamps, aggregated metrics, run type, relationships to all child records.
- **`LocationPoint`**, **`HRReading`** (RR intervals JSON-serialized), **`SplitRecord`**, **`LapRecord`**: per-run child records.
- **`HRDriftResult`**: first/second-half HR averages, drift %, aerobic threshold estimate.
- **`RunType`** enum: `.normal` | `.hrDriftTest`
- **`RunState`** enum: `.idle` | `.running` | `.paused` | `.completed`
- **`DistanceUnit`** enum: `.miles` (1609.344 m) | `.kilometers` (1000 m)

### View Structure (`Views/`)

Tab-based navigation via `ContentView`:

1. **Home tab** — HR device status, "Start Run" / "HR Drift Test" buttons, last 5 runs. `RunSetupSheet` configures split interval before launch.
2. **Active Run** (full-screen cover) — 3×3 metric tile grid (HR, Pace, Cadence, Distance, Time, Split), live route map, split list, control bar (Pause / Resume / Lap / Stop).
3. **History tab** — swipeable run list → `RunDetailView` (map, stats grid, splits, laps, drift card).
4. **Settings tab** — unit toggle, split distance stepper, Polar H10 pairing, HealthKit auth status.
5. **HR Drift Test flow** — `DriftTestSetupView` (duration slider) → `DriftTestActiveView` (minimalist HR display) → `DriftTestResultView` (pass/fail badge, guidance).

Key reusable components: `MetricTileView`, `RunMapView` (UIViewRepresentable wrapping MKMapView), `SplitListView`, `RunControlBar`, `HRDeviceStatusView`.

### Utilities (`Utils/`)

`Formatters.swift` — centralised formatting for pace ("M:SS"), duration ("H:MM:SS" / "MM:SS"), distance, HR, cadence, drift %, and dates. Always use these formatters; don't inline format logic in views.

## Key Business Logic

**Auto-splits**: `RunSession` compares cumulative distance against the configured interval. On threshold crossing it closes the current split accumulator (avg HR, avg cadence) and opens a new one. Recorded as `SplitRecord` with `trigger: .auto`.

**HR Drift Test**: After the run, `RunSession` splits HR readings at the midpoint by time. Drift % = `((HRb − HRa) / HRa) × 100`. Pass threshold is < 5% (below aerobic threshold). Result stored in `HRDriftResult`.

**Persistence timing**: `RunSummaryView.onAppear` triggers the final save to SwiftData and HealthKit — this is the one completion path; don't add duplicate save calls elsewhere.
