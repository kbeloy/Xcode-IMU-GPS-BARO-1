import Foundation

final class CSVLogger {
    private var isHeaderWritten = false
    private var url: URL!
    private let dateFormatter: ISO8601DateFormatter
    private(set) var reachedMaxSize = false

    private let maxFileSizeBytes: UInt64 = 100 * 1024 * 1024 // 100 MB

    init() {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        dateFormatter = iso
    }

    func startNewLog() {
        let now = Date()
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd_HHmm-ss-SSS"
        let filename = df.string(from: now) + ".csv"

        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        url = docs.appendingPathComponent(filename)

        FileManager.default.createFile(atPath: url.path, contents: nil)
        isHeaderWritten = false
        reachedMaxSize = false
    }

    func writeHeaderIfNeeded() {
        guard !isHeaderWritten else { return }
        let header = [
            "Timestamp",
            "Latitude","Longitude","AltitudeM","SpeedMS","HAccM","VAccM","HeadingDeg",
            "AccelX","AccelY","AccelZ",
            "GyroX","GyroY","GyroZ",
            "RollDeg","PitchDeg","YawDeg",
            "RelAltitudeM","PressureKPa"
        ].joined(separator: ",") + "\n"
        append(header)
        isHeaderWritten = true
    }

    func log(loc: LocationManager, motion: MotionManager, alti: AltimeterManager) {
        guard url != nil, !reachedMaxSize else { return }
        writeHeaderIfNeeded()
        let ts = dateFormatter.string(from: Date())
        let line = [
            ts,
            fmt(loc.latitude), fmt(loc.longitude), fmt(loc.altitudeM),
            fmt(loc.speedMS), fmt(loc.hAccM), fmt(loc.vAccM), fmt(loc.headingDeg),
            fmt(motion.accel?.x), fmt(motion.accel?.y), fmt(motion.accel?.z),
            fmt(motion.gyro?.x), fmt(motion.gyro?.y), fmt(motion.gyro?.z),
            fmt(motion.attitudeDeg?.roll), fmt(motion.attitudeDeg?.pitch), fmt(motion.attitudeDeg?.yaw),
            fmt(alti.relativeAltitudeM), fmt(alti.pressureKPa)
        ].joined(separator: ",") + "\n"
        append(line)
    }

    private func fmt(_ v: Double?) -> String {
        guard let v = v else { return "" }
        return String(format: "%.6f", v)
    }

    private func append(_ string: String) {
        guard let url = url, let data = string.data(using: .utf8) else { return }
        do {
            if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
               let size = attrs[.size] as? UInt64,
               size >= maxFileSizeBytes {
                reachedMaxSize = true
                print("CSVLogger: Max size reached (\(size) bytes)")
                return
            }
            let handle = try FileHandle(forWritingTo: url)
            defer { try? handle.close() }
            try handle.seekToEnd()
            try handle.write(contentsOf: data)
        } catch {
            print("CSV write error:", error)
        }
    }

    func fileURL() -> URL? { url }
}
