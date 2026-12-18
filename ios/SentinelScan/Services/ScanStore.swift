import Foundation
import CryptoKit
import UserNotifications

@MainActor final class ScanStore: ObservableObject {
    @Published var reports: [ScanReport] = [] {
        didSet {
            if let data = try? JSONEncoder().encode(reports) {
                UserDefaults.standard.set(data, forKey: "sentinel.reports")
            }
        }
    }
    @Published var isScanning = false
    @Published var protectionEnabled = false
    @Published var status = "Koruma durumu kontrol edilmeli"

    init() {
        if let data = UserDefaults.standard.data(forKey: "sentinel.reports"),
           let saved = try? JSONDecoder().decode([ScanReport].self, from: data) {
            reports = saved
        }
    }

    private let quarantineFolder: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let folder = base.appendingPathComponent("SentinelScan/Quarantine", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }()

    func requestNotificationPermission() async {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            status = granted ? "Bildirim izni verildi" : "Bildirim izni kapalı"
        } catch { status = "Bildirim izni alınamadı: \(error.localizedDescription)" }
    }

    func scan(url: URL) async {
        guard !isScanning else { return }
        isScanning = true
        defer { isScanning = false }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }

        do {
            let values = try url.resourceValues(forKeys: [.fileSizeKey])
            let data = try Data(contentsOf: url, options: [.mappedIfSafe])
            let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            // This starter performs safe static triage only. It does not execute files.
            let findings = Self.staticFindings(data: data, name: url.lastPathComponent)
            let score = min(100, findings.count * 25)
            let verdict: Verdict = score >= 75 ? .malicious : (score >= 25 ? .suspicious : .clean)
            var action = "İşlem yok"
            if verdict == .malicious {
                action = "Karantina"
            }
            let report = ScanReport(date: Date(), fileName: url.lastPathComponent,
                size: Int64(values.fileSize ?? data.count), sha256: digest,
                verdict: verdict, riskScore: score, findings: findings, action: action)
            reports.insert(report, at: 0)
            if verdict == .malicious {
                await quarantine(url: url)
                await notify(report: report)
            }
        } catch {
            status = "Tarama başarısız: \(error.localizedDescription)"
        }
    }

    private func quarantine(url: URL) async {
        // Only files selected by the user and readable by this app can be quarantined.
        do {
            let destination = quarantineFolder.appendingPathComponent(UUID().uuidString + "-" + url.lastPathComponent)
            try FileManager.default.copyItem(at: url, to: destination)
            status = "Karantina kopyası oluşturuldu. Kaynak dosya otomatik silinmedi."
        } catch { status = "Karantina oluşturulamadı: \(error.localizedDescription)" }
    }

    private func notify(report: ScanReport) async {
        let content = UNMutableNotificationContent()
        content.title = "SentinelScan: Tehdit şüphesi"
        content.body = "\(report.fileName) analiz edildi. Raporu açmak için dokunun."
        content.sound = .default
        content.userInfo = ["reportID": report.id.uuidString]
        let request = UNNotificationRequest(identifier: report.id.uuidString, content: content, trigger: nil)
        try? await UNUserNotificationCenter.current().add(request)
    }

    private static func staticFindings(data: Data, name: String) -> [String] {
        var findings: [String] = []
        let lowerName = name.lowercased()
        if [".exe", ".dll", ".scr", ".bat", ".cmd", ".ps1"].contains(where: lowerName.hasSuffix) {
            findings.append("Çalıştırılabilir Windows dosyası: iOS'ta çalıştırılmaz; kaynağını doğrulayın.")
        }
        let sample = String(decoding: data.prefix(2_000_000), as: UTF8.self).lowercased()
        for marker in ["powershell -enc", "credential dump", "keylogger", "ransomware"] {
            if sample.contains(marker) { findings.append("Şüpheli metin göstergesi: \(marker)") }
        }
        return findings
    }
}
