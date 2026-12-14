import Foundation

/// 一个倒计时事件。App 与 Widget 共用此模型。
struct CountdownEvent: Codable, Identifiable, Equatable, Hashable {
    var id: UUID
    var title: String
    var emoji: String
    var targetDate: Date
    var tint: String          // 十六进制颜色,如 #5B84FF
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        emoji: String = "⏳",
        targetDate: Date,
        tint: String = "#5B84FF",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.emoji = emoji
        self.targetDate = targetDate
        self.tint = tint
        self.createdAt = createdAt
    }

    var isExpired: Bool {
        targetDate <= Date()
    }

    /// 距离目标的剩余时间(按组件拆分)
    var remaining: DateComponents {
        let now = Date()
        if targetDate <= now {
            return DateComponents(day: 0, hour: 0, minute: 0, second: 0)
        }
        return Calendar.current.dateComponents(
            [.day, .hour, .minute, .second],
            from: now,
            to: targetDate
        )
    }
}
