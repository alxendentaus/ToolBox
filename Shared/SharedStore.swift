import Foundation

/// App 与 Widget 之间的数据共享层。
/// 通过 App Group 的 UserDefaults 交换数据,两个 target 必须使用同一个 suiteName。
enum SharedStore {
    static let suiteName = "group.com.example.toolbox"
    static let eventsKey = "countdown_events"

    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: suiteName)
    }

    /// 读取所有倒计时事件
    static func loadEvents() -> [CountdownEvent] {
        guard let data = defaults?.data(forKey: eventsKey) else { return [] }
        do {
            return try JSONDecoder().decode([CountdownEvent].self, from: data)
        } catch {
            print("SharedStore decode error: \(error)")
            return []
        }
    }

    /// 保存所有倒计时事件(供 App 调用)
    static func saveEvents(_ events: [CountdownEvent]) {
        guard let data = try? JSONEncoder().encode(events) else { return }
        defaults?.set(data, forKey: eventsKey)
    }

    /// 找出最近的、尚未到期的事件(供 Widget 显示)
    static func nextUpcomingEvent(now: Date = Date()) -> CountdownEvent? {
        loadEvents()
            .filter { $0.targetDate > now }
            .sorted { $0.targetDate < $1.targetDate }
            .first
    }
}
