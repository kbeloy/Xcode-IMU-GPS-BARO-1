//
//  AltimeterManager.swift
//  SensorSampler
//
//  Created by Kevin Beloy on 9/13/25.
//

import Foundation
import CoreMotion

final class AltimeterManager: ObservableObject {
    private let altimeter = CMAltimeter()
    @Published var relativeAltitudeM: Double?
    @Published var pressureKPa: Double?

    func start() {
        guard CMAltimeter.isRelativeAltitudeAvailable() else { return }
        altimeter.startRelativeAltitudeUpdates(to: OperationQueue.main) { [weak self] data, error in
            guard error == nil, let d = data else { return }
            self?.relativeAltitudeM = d.relativeAltitude.doubleValue
            self?.pressureKPa = d.pressure.doubleValue
        }
    }

    func stop() {
        altimeter.stopRelativeAltitudeUpdates()
    }
}
