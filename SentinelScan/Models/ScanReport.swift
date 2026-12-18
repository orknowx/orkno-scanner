import Foundation

enum Verdict: String, Codable {
    case clean = "Temiz", suspicious = "Şüpheli", malicious = "Zararlı"
}
struct ScanReport: Identifiable, Codable {
    var id = UUID()
    let date: Date
    let fileName: String
    let size: Int64
    let sha256: String
    let verdict: Verdict
    let riskScore: Int
    let findings: [String]
    var action: String
}
