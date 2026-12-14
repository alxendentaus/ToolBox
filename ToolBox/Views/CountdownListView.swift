import SwiftUI
import Combine

struct CountdownListView: View {
    @EnvironmentObject var store: CountdownStore
    @State private var showAddSheet = false
    @State private var editing: CountdownEvent?
    @State private var now = Date()

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            Group {
                if store.events.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("倒计时")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                CountdownEditView(mode: .add) { newEvent in
                    store.add(newEvent)
                }
            }
            .sheet(item: $editing) { event in
                CountdownEditView(mode: .edit(event)) { updated in
                    store.update(updated)
                }
            }
        }
        .onReceive(timer) { date in now = date }
    }

    // MARK: - 空状态
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "timer")
                .font(.system(size: 64))
                .foregroundStyle(.tint)
            Text("还没有倒计时")
                .font(.title2.bold())
            Text("点右上角 + 添加一个,比如\n生日、考试、发工资的日子")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    // MARK: - 列表
    private var list: some View {
        List {
            ForEach(sortedEvents) { event in
                CountdownRow(event: event, now: now)
                    .contentShape(Rectangle())
                    .onTapGesture { editing = event }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            store.delete(event)
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
            }
            if store.events.contains(where: { $0.isExpired }) {
                Button("清除已到期") { store.clearExpired() }
                    .foregroundStyle(.secondary)
            }
        }
        .listStyle(.insetGrouped)
    }

    private var sortedEvents: [CountdownEvent] {
        store.events.sorted {
            if $0.isExpired != $1.isExpired { return !$0.isExpired }
            return $0.targetDate < $1.targetDate
        }
    }
}

/// 单个倒计时行,每秒刷新
struct CountdownRow: View {
    let event: CountdownEvent
    let now: Date

    private var parts: (d: Int, h: Int, m: Int, s: Int) {
        CountdownFormatter.parts(for: event, now: now)
    }

    var body: some View {
        HStack(spacing: 14) {
            Text(event.emoji)
                .font(.title)
                .frame(width: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.headline)
                Text(event.targetDate, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if event.isExpired {
                Text("已到期")
                    .font(.subheadline.bold())
                    .foregroundStyle(.orange)
            } else {
                HStack(spacing: 6) {
                    if parts.d > 0 {
                        timeBlock(value: parts.d, unit: "天")
                    }
                    timeBlock(value: parts.h, unit: "时")
                    timeBlock(value: parts.m, unit: "分")
                    timeBlock(value: parts.s, unit: "秒")
                }
                .monospacedDigit()
            }
        }
        .padding(.vertical, 6)
    }

    private func timeBlock(value: Int, unit: String) -> some View {
        VStack(spacing: 0) {
            Text(String(format: "%02d", value))
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(hex: event.tint))
            Text(unit)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(minWidth: 30)
    }
}
