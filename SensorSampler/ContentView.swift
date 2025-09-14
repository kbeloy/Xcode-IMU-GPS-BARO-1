import SwiftUI

struct ContentView: View {
    @StateObject private var loc = LocationManager()
    @StateObject private var motion = MotionManager()
    @StateObject private var alti = AltimeterManager()
    @State private var running = false

    private let logger = CSVLogger()
    @State private var timer: Timer?
    @State private var showShare = false
    @State private var fileLimitReached = false

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("GPS / Location")) {
                    KV("Latitude", format(loc.latitude))
                    KV("Longitude", format(loc.longitude))
                    KV("Altitude", format(loc.altitudeM, suffix: " m"))
                    KV("Speed", speedString(loc.speedMS))
                    KV("H-Accuracy", format(loc.hAccM, suffix: " m"))
                    KV("V-Accuracy", format(loc.vAccM, suffix: " m"))
                    KV("Heading", format(loc.headingDeg, suffix: "°"))
                }

                Section(header: Text("IMU")) {
                    if let a = motion.accel {
                        KV("Accel X", String(format: "%.3f g", a.x))
                        KV("Accel Y", String(format: "%.3f g", a.y))
                        KV("Accel Z", String(format: "%.3f g", a.z))
                    } else { Text("Accelerometer: —") }

                    if let g = motion.gyro {
                        KV("Gyro X", String(format: "%.3f rad/s", g.x))
                        KV("Gyro Y", String(format: "%.3f rad/s", g.y))
                        KV("Gyro Z", String(format: "%.3f rad/s", g.z))
                    } else { Text("Gyroscope: —") }

                    if let att = motion.attitudeDeg {
                        KV("Roll", String(format: "%.1f°", att.roll))
                        KV("Pitch", String(format: "%.1f°", att.pitch))
                        KV("Yaw", String(format: "%.1f°", att.yaw))
                    } else { Text("Attitude: —") }
                }

                Section(header: Text("Barometer")) {
                    KV("Rel. Altitude", format(alti.relativeAltitudeM, suffix: " m"))
                    if let kPa = alti.pressureKPa {
                        KV("Pressure", String(format: "%.3f kPa (%.1f hPa)", kPa, kPa * 10.0))
                    } else { Text("Pressure: —") }
                }

                if fileLimitReached {
                    Section {
                        Text("⚠️ File size limit reached (100 MB). Logging stopped.")
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("Sensor Sampler")
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button(running ? "Stop" : "Start") { toggle() }
                    Button("Share") { showShare = true }
                        .disabled(running || logger.fileURL() == nil)
                }
            }
            .sheet(isPresented: $showShare) {
                if let url = logger.fileURL() {
                    ShareSheet(activityItems: [url])
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func toggle() {
        running.toggle()
        if running {
            logger.startNewLog()
            loc.start()
            motion.start()
            alti.start()
            fileLimitReached = false
            timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
                logger.log(loc: loc, motion: motion, alti: alti)
                if logger.reachedMaxSize {
                    stopLoggingDueToLimit()
                }
            }
        } else {
            stopLogging()
        }
    }

    private func stopLoggingDueToLimit() {
        stopLogging()
        fileLimitReached = true
    }

    private func stopLogging() {
        running = false
        loc.stop()
        motion.stop()
        alti.stop()
        timer?.invalidate()
        timer = nil
    }

    private func format(_ v: Double?, suffix: String = "") -> String {
        guard let v = v else { return "—" }
        return String(format: "%.6f%@", v, suffix)
    }

    private func speedString(_ mps: Double?) -> String {
        guard let mps = mps else { return "—" }
        let mph = mps * 2.23693629
        let kts = mps * 1.94384449
        return String(format: "%.2f m/s  (%.1f mph • %.1f kt)", mps, mph, kts)
    }
}

// Simple label/value row
private struct KV: View {
    let key: String
    let value: String
    init(_ key: String, _ value: String) { self.key = key; self.value = value }
    var body: some View {
        HStack {
            Text(key)
            Spacer()
            Text(value)
                .font(.system(.body, design: .monospaced))
                .foregroundColor(.secondary)
        }
    }
}
