import Foundation

/// App 与 Widget 之间的数据共享层。
/// 通过 App Group 的 UserDefaults 交换数据。
///
/// 侧载重签注意:
/// SideStore / AltStore 用你的 Apple ID 重签时,会在你的 Team 下新建一个 App Group
/// (名字通常是 "原 group 名 + Team ID"),并把它写进 Info.plist 的 ALTAppGroups。
/// 代码里写死的 group 名在重签后就失效了,所以读写时都要把 ALTAppGroups 考虑进来,
/// 否则主 App 写的数据小组件读不到(一直显示空白/默认值)。
enum SharedStore {
    static let eventsKey = "countdown_events"
    static let fallbackSuiteName = "group.com.example.toolbox"

    /// 所有可能的 App Group 名:优先侧载工具注入的,再带上工程里写死的。
    static var candidateSuiteNames: [String] {
        var names: [String] = []
        if let groups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] {
            names.append(contentsOf: groups)
        }
        names.append(fallbackSuiteName)
        var seen = Set<String>()
        return names.filter { seen.insert($0).inserted }
    }

    private static var allDefaults: [UserDefaults] {
        candidateSuiteNames.compactMap { UserDefaults(suiteName: $0) }
    }

    /// 读取所有倒计时事件。遍历所有候选 group,取第一个读到有效数据的,
    /// 这样无论签名方式如何(App Store / 侧载 / Xcode 直接装)都能对上。
    static func loadEvents() -> [CountdownEvent] {
        for store in allDefaults {
            guard let data = store.data(forKey: eventsKey) else { continue }
            if let events = try? JSONDecoder().decode([CountdownEvent].self, from: data) {
                return events
            }
        }
        return []
    }

    /// 保存所有倒计时事件(供 App 调用)。写入所有候选 group,
    /// 保证小组件无论从哪个 group 读都能拿到。
    static func saveEvents(_ events: [CountdownEvent]) {
        guard let data = try? JSONEncoder().encode(events) else { return }
        for store in allDefaults {
            store.set(data, forKey: eventsKey)
        }
    }

    /// 找出最近的、尚未到期的事件(供 Widget 显示)
    static func nextUpcomingEvent(now: Date = Date()) -> CountdownEvent? {
        loadEvents()
            .filter { $0.targetDate > now }
            .sorted { $0.targetDate < $1.targetDate }
            .first
    }
}
