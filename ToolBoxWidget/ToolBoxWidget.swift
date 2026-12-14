import WidgetKit
import SwiftUI

// MARK: - Timeline Entry
struct CountdownEntry: TimelineEntry {
    let date: Date
    let event: CountdownEvent?
}

// MARK: - Provider
struct CountdownProvider: TimelineProvider {
    func placeholder(in context: Context) -> CountdownEntry {
        CountdownEntry(date: Date(), event: sampleEvent)
    }

    func getSnapshot(in context: Context, completion: @escaping (CountdownEntry) -> Void) {
        completion(CountdownEntry(date: Date(), event: SharedStore.nextUpcomingEvent()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CountdownEntry>) -> Void) {
        let now = Date()
        var entries: [CountdownEntry] = []

        if let event = SharedStore.nextUpcomingEvent(now: now) {
            // 从现在到目标时间,按每个整点生成一个 entry,
            // 让 Widget 至少每小时能刷新一次数字。最多生成 48 个,避免超出预算。
            var cursor = now
            var count = 0
            while cursor < event.targetDate && count < 48 {
                entries.append(CountdownEntry(date: cursor, event: event))
                cursor = Calendar.current.date(byAdding: .hour, value: 1, to: cursor) ?? cursor.addingTimeInterval(3600)
                count += 1
            }
            // 到期后显示"已到期"的 entry
            entries.append(CountdownEntry(date: event.targetDate.addingTimeInterval(1), event: event))
        } else {
            entries.append(CountdownEntry(date: now, event: nil))
        }

        // 两小时后重新请求时间线,保证数据同步(如用户在 App 里新增了倒计时)
        let refresh = Calendar.current.date(byAdding: .hour, value: 2, to: now) ?? now.addingTimeInterval(7200)
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }

    private var sampleEvent: CountdownEvent {
        CountdownEvent(
            title: "示例倒计时",
            emoji: "⏳",
            targetDate: Date().addingTimeInterval(3 * 86400 + 5 * 3600)
        )
    }
}

// MARK: - Widget View
struct CountdownWidgetEntryView: View {
    var entry: CountdownProvider.Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        Group {
            if let event = entry.event {
                content(for: event)
            } else {
                emptyView
            }
        }
        .containerBackground(for: .widget) {
            Color(uiColor: .secondarySystemBackground)
        }
    }

    @ViewBuilder
    private func content(for event: CountdownEvent) -> some View {
        let parts = CountdownFormatter.parts(for: event, now: entry.date)
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(event.emoji)
                Text(event.title)
                    .font(.caption.bold())
                    .lineLimit(1)
                Spacer()
            }
            .foregroundStyle(.secondary)

            Spacer(minLength: 2)

            if parts.d > 0 {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(parts.d)")
                        .font(.system(size: bigFontSize, design: .rounded, weight: .bold))
                        .foregroundStyle(Color(hex: event.tint))
                    Text("天")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(String(format: "%02d:%02d", parts.h, parts.m))
                        .font(.system(size: smallFontSize, design: .rounded, weight: .semibold))
                        .monospacedDigit()
                }
            } else {
                Text(String(format: "%02d:%02d:%02d", parts.h, parts.m, parts.s))
                    .font(.system(size: bigFontSize - 6, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Color(hex: event.tint))
                    .minimumScaleFactor(0.7)
            }

            if family != .systemSmall {
                Text(event.targetDate, style: .date)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding()
    }

    private var emptyView: some View {
        VStack(spacing: 8) {
            Image(systemName: "timer")
                .font(.title)
                .foregroundStyle(.secondary)
            Text("打开 App 添加倒计时")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private var bigFontSize: CGFloat {
        family == .systemSmall ? 34 : 40
    }
    private var smallFontSize: CGFloat {
        family == .systemSmall ? 16 : 20
    }
}

// MARK: - Widget 定义
struct CountdownWidget: Widget {
    let kind: String = "CountdownWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CountdownProvider()) { entry in
            CountdownWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("倒计时")
        .description("显示最近的一个倒计时,点击可打开 App。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct ToolBoxWidgetBundle: WidgetBundle {
    var body: some Widget {
        CountdownWidget()
    }
}
