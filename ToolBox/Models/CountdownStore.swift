import SwiftUI
import WidgetKit
import UserNotifications

/// 倒计时事件的管理中心。任何增删改都会:
/// 1. 持久化到 App Group 共享存储
/// 2. 安排本地通知提醒
/// 3. 通知 Widget 刷新时间线
final class CountdownStore: ObservableObject {
    @Published var events: [CountdownEvent] = []

    init() {
        load()
    }

    // MARK: - 增删改

    func add(_ event: CountdownEvent) {
        events.append(event)
        commit()
    }

    func update(_ event: CountdownEvent) {
        guard let idx = events.firstIndex(where: { $0.id == event.id }) else { return }
        events[idx] = event
        commit()
    }

    func delete(at offsets: IndexSet) {
        let removed = offsets.compactMap { events.indices.contains($0) ? events[$0] : nil }
        cancelNotifications(for: removed)
        events.remove(atOffsets: offsets)
        commit()
    }

    func delete(_ event: CountdownEvent) {
        guard let idx = events.firstIndex(where: { $0.id == event.id }) else { return }
        cancelNotifications(for: [event])
        events.remove(at: idx)
        commit()
    }

    func clearExpired() {
        let expired = events.filter { $0.isExpired }
        cancelNotifications(for: expired)
        events.removeAll { $0.isExpired }
        commit()
    }

    // MARK: - 持久化 + 副作用

    private func commit() {
        SharedStore.saveEvents(events)
        scheduleNotifications()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func load() {
        events = SharedStore.loadEvents()
    }

    // MARK: - 本地通知

    private func scheduleNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized else { return }
            for event in self.events where !event.isExpired {
                let content = UNMutableNotificationContent()
                content.title = "倒计时结束"
                content.body = "\(event.emoji) \(event.title) 时间到啦!"
                content.sound = .default

                let trigger = UNTimeIntervalNotificationTrigger(
                    timeInterval: max(1, event.targetDate.timeIntervalSinceNow),
                    repeats: false
                )
                let request = UNNotificationRequest(
                    identifier: event.id.uuidString,
                    content: content,
                    trigger: trigger
                )
                center.add(request, withCompletionHandler: nil)
            }
        }
    }

    private func cancelNotifications(for items: [CountdownEvent]) {
        let ids = items.map { $0.id.uuidString }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    /// 请求通知权限(在 App 启动时调用一次)
    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }
}
