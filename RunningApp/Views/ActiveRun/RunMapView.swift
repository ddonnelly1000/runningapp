import SwiftUI
import MapKit
import CoreLocation

struct RunMapView: UIViewRepresentable {
    var locationPoints: [CLLocation]

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.showsUserLocation = true
        map.mapType = .standard
        map.delegate = context.coordinator
        map.isZoomEnabled = true
        map.isScrollEnabled = true
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        map.removeOverlays(map.overlays)
        guard locationPoints.count > 1 else { return }

        let coords = locationPoints.map { $0.coordinate }
        let polyline = MKPolyline(coordinates: coords, count: coords.count)
        map.addOverlay(polyline, level: .aboveRoads)

        // Keep map centered on most recent point
        if let last = locationPoints.last {
            let region = MKCoordinateRegion(
                center: last.coordinate,
                latitudinalMeters: 400,
                longitudinalMeters: 400
            )
            map.setRegion(region, animated: true)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    class Coordinator: NSObject, MKMapViewDelegate {
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            guard let polyline = overlay as? MKPolyline else {
                return MKOverlayRenderer(overlay: overlay)
            }
            let renderer = MKPolylineRenderer(polyline: polyline)
            renderer.strokeColor = UIColor.systemBlue
            renderer.lineWidth = 4
            renderer.lineCap = .round
            return renderer
        }
    }
}
