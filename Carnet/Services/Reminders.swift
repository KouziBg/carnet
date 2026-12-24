import Foundation
import UserNotifications

/// Rappels locaux. Aucun serveur, aucune notification push.
enum Reminders {
    private static let weighIn = "rappel.pesee"
    private static let export = "rappel.export"

    static func requestAccess() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Reprogramme tout selon les réglages.
    static func apply(_ preferences: Preferences) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [weighIn, export])
        if preferences.weighInReminder {
            var time = DateComponents()
            time.hour = preferences.weighInMinute / 60
            time.minute = preferences.weighInMinute % 60
            center.add(request(weighIn, "La balance t'attend", "À jeun, avant le café. Dix secondes et c'est fait.", time))
        }
        if preferences.exportReminder {
            var time = DateComponents()
            time.weekday = 1 // dimanche
            time.hour = 18
            time.minute = 0
            center.add(request(export, "Sauvegarde de la semaine", "Exporte tes données, puis réinstalle l'app depuis Xcode si besoin.", time))
        }
    }

    private static func request(_ id: String, _ title: String, _ body: String, _ time: DateComponents) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        return UNNotificationRequest(identifier: id, content: content,
                                     trigger: UNCalendarNotificationTrigger(dateMatching: time, repeats: true))
    }
}
