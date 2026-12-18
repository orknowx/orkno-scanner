import SwiftUI
import UserNotifications

@main
final class NotificationRouter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationRouter()
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let id = response.notification.request.content.userInfo["reportID"] as? String
        NotificationCenter.default.post(name: .sentinelOpenReport, object: id)
        completionHandler()
    }
}
extension Notification.Name {
    static let sentinelOpenReport = Notification.Name("sentinelOpenReport")
}

struct SentinelScanApp: App {
    @StateObject private var store = ScanStore()
    init() { UNUserNotificationCenter.current().delegate = NotificationRouter.shared }
    var body: some Scene {
        WindowGroup { ContentView().environmentObject(store) }
    }
}
