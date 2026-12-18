import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject var store: ScanStore
    @State private var showImporter = false
    @State private var selectedReport: ScanReport?

    var body: some View {
        TabView {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 18) {
                        statusCard
                        Button { showImporter = true } label: {
                            Label("Dosya tara", systemImage: "doc.viewfinder")
                                .font(.headline).frame(maxWidth: .infinity).padding()
                                .background(Color.cyan).foregroundStyle(.black).clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .disabled(store.isScanning)
                        if store.isScanning { ProgressView("Dosya analiz ediliyor…") }
                        HStack {
                            stat("Tarama", "\(store.reports.count)")
                            stat("Şüpheli", "\(store.reports.filter { $0.verdict != .clean }.count)")
                        }
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Son analizler").font(.title3.bold())
                            ForEach(store.reports) { report in
                                Button { selectedReport = report } label: { reportRow(report) }
                                    .buttonStyle(.plain)
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.padding()
                }
                .background(Color(uiColor: .systemGroupedBackground))
                .navigationTitle("SentinelScan")
                .fileImporter(isPresented: $showImporter, allowedContentTypes: [.item], allowsMultipleSelection: false) { result in
                    if case .success(let urls) = result, let url = urls.first {
                        Task { await store.scan(url: url) }
                    }
                }
                .sheet(item: $selectedReport) { ReportView(report: $0) }
            }.tabItem { Label("Koruma", systemImage: "shield.lefthalf.filled") }

            NavigationStack {
                List {
                    Section("Koruma durumu") {
                        Label("Ağ filtresi: henüz yapılandırılmadı", systemImage: "network")
                        Text("Sürekli VPN/DNS koruması için Apple Network Extension entitlement'ı ve uygun sağlayıcı yapılandırması gerekir. Bu başlangıç paketi aktif VPN tüneli kurmaz.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Section("Gizlilik ve izinler") {
                        Button("Bildirim iznini iste") { Task { await store.requestNotificationPermission() } }
                        Text("Dosya erişimi, iOS dosya seçicisinde kullanıcı tarafından seçilen dosyalarla sınırlıdır.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }.navigationTitle("Ayarlar")
            }.tabItem { Label("Ayarlar", systemImage: "gearshape") }
        }
        .task { await store.requestNotificationPermission() }
        .onReceive(NotificationCenter.default.publisher(for: .sentinelOpenReport)) { event in
            guard let rawID = event.object as? String,
                  let id = UUID(uuidString: rawID),
                  let report = store.reports.first(where: { $0.id == id }) else { return }
            selectedReport = report
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("SENTINELSCAN", systemImage: "checkmark.shield.fill").font(.caption.bold()).foregroundStyle(.cyan)
            Text("Cihazın güvenliği").font(.title2.bold())
            Text(store.status).font(.subheadline).foregroundStyle(.secondary)
            Text("Dosyaları seçerek analiz et. Bu sürüm arka planda sürekli çalışan antivirüs değildir.")
                .font(.footnote).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading).padding()
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 18))
    }
    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading) { Text(value).font(.title.bold()); Text(title).font(.caption).foregroundStyle(.secondary) }
            .frame(maxWidth: .infinity, alignment: .leading).padding()
            .background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 14))
    }
    private func reportRow(_ report: ScanReport) -> some View {
        HStack {
            Image(systemName: report.verdict == .clean ? "checkmark.shield" : "exclamationmark.triangle")
                .foregroundStyle(report.verdict == .clean ? .green : .orange)
            VStack(alignment: .leading) {
                Text(report.fileName).font(.headline)
                Text(report.verdict.rawValue + " • Risk \(report.riskScore)/100").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
        }.padding(.vertical, 5)
    }
}

struct ReportView: View {
    let report: ScanReport
    var body: some View {
        NavigationStack {
            List {
                LabeledContent("Dosya", value: report.fileName)
                LabeledContent("Sonuç", value: report.verdict.rawValue)
                LabeledContent("Risk skoru", value: "\(report.riskScore)/100")
                LabeledContent("Boyut", value: ByteCountFormatter.string(fromByteCount: report.size, countStyle: .file))
                Section("SHA-256") { Text(report.sha256).font(.caption.monospaced()).textSelection(.enabled) }
                Section("Bulgular") {
                    if report.findings.isEmpty { Text("Bu basit statik kontrolde eşleşme bulunmadı. Bu, dosyanın kesinlikle güvenli olduğu anlamına gelmez.") }
                    ForEach(report.findings, id: \.self) { Text($0) }
                }
                LabeledContent("Müdahale", value: report.action)
            }.navigationTitle("Analiz raporu").navigationBarTitleDisplayMode(.inline)
        }
    }
}
