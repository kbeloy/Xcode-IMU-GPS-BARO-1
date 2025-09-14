//
//  MotionManager.swift
//  SensorSampler
//
//  Created by Kevin Beloy on 9/13/25.
//

import Foundation
import CoreMotion

final class MotionManager: ObservableObject {
    private let motion = CMMotionManager()

    @Published var accel: CMAcceleration?
    @Published var gyro: CMRotationRate?
    @Published var attitudeDeg: (roll: Double, pitch: Double, yaw: Double)?

    func start() {
        let hz = 500.0
        motion.accelerometerUpdateInterval = 1.0 / hz
        motion.gyroUpdateInterval = 1.0 / hz
        motion.deviceMotionUpdateInterval = 1.0 / hz

        let queue = OperationQueue()
        queue.name = "MotionQueue"

        if motion.isAccelerometerAvailable {
            motion.startAccelerometerUpdates(to: queue) { [weak self] data, _ in
                guard let data = data else { return }
                DispatchQueue.main.async { self?.accel = data.acceleration }
            }
        }

        if motion.isGyroAvailable {
            motion.startGyroUpdates(to: queue) { [weak self] data, _ in
                guard let data = data else { return }
                DispatchQueue.main.async { self?.gyro = data.rotationRate }
            }
        }

        if motion.isDeviceMotionAvailable {
            motion.startDeviceMotionUpdates(using: .xArbitraryCorrectedZVertical, to: queue) { [weak self] data, _ in
                guard let att = data?.attitude else { return }
                let toDeg = 180.0 / .pi
                DispatchQueue.main.async {
                    self?.attitudeDeg = (att.roll * toDeg, att.pitch * toDeg, att.yaw * toDeg)
                }
            }
        }
    }

    func stop() {
        motion.stopAccelerometerUpdates()
        motion.stopGyroUpdates()
        motion.stopDeviceMotionUpdates()
    }
}
