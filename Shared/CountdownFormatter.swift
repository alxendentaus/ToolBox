import Foundation

/// 倒计时的统一格式化逻辑,App 与 Widget 共用。
enum CountdownFormatter {
    /// 大字显示用的分段:天 / 时 / 分 / 秒
    static func parts(for event: CountdownEvent, now: Date = Date()) -> (d: Int, h: Int, m: Int, s: Int) {
        guard event.targetDate > now else { return (0, 0, 0, 0) }
        let diff = Int(event.targetDate.timeIntervalSince(now))
        return (diff / 86400, (diff % 86400) / 3600, (diff % 3600) / 60, diff % 60)
    }

    /// 一行简短文字,Widget 用。例如 "3天 05:12" 或 "05:12:30"
    static func compactText(for event: CountdownEvent, now: Date = Date()) -> String {
        let p = parts(for: event, now: now)
        if p.d > 0 {
            return String(format: "%d天 %02d:%02d", p.d, p.h, p.m)
        }
        return String(format: "%02d:%02d:%02d", p.h, p.m, p.s)
    }
}
