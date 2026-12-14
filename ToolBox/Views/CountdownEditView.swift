import SwiftUI

struct CountdownEditView: View {
    enum Mode {
        case add
        case edit(CountdownEvent)
    }

    let mode: Mode
    let onSave: (CountdownEvent) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var emoji: String
    @State private var targetDate: Date
    @State private var tint: String

    private let emojis = ["⏳", "🎂", "🎉", "📅", "✈️", "💰", "🎓", "💍", "🏖️", "🎄"]
    private let colors = ["#5B84FF", "#FF6B6B", "#22C55E", "#F59E0B", "#A855F7", "#EC4899"]

    init(mode: Mode, onSave: @escaping (CountdownEvent) -> Void) {
        self.mode = mode
        self.onSave = onSave
        switch mode {
        case .add:
            _title = State(initialValue: "")
            _emoji = State(initialValue: "⏳")
            _targetDate = State(initialValue: Date().addingTimeInterval(86400))
            _tint = State(initialValue: "#5B84FF")
        case .edit(let event):
            _title = State(initialValue: event.title)
            _emoji = State(initialValue: event.emoji)
            _targetDate = State(initialValue: event.targetDate)
            _tint = State(initialValue: event.tint)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("名称") {
                    TextField("例如:圣诞节", text: $title)
                }

                Section("图标") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(emojis, id: \.self) { e in
                            Button {
                                emoji = e
                            } label: {
                                Text(e)
                                    .font(.title2)
                                    .frame(width: 44, height: 44)
                                    .background(emoji == e ? Color.accentColor.opacity(0.2) : Color.clear)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Section("目标时间") {
                    DatePicker("日期与时间", selection: $targetDate, displayedComponents: [.date, .hourAndMinute])
                        .datePickerStyle(.compact)
                }

                Section("颜色") {
                    HStack(spacing: 14) {
                        ForEach(colors, id: \.self) { c in
                            Button {
                                tint = c
                            } label: {
                                Circle()
                                    .fill(Color(hex: c))
                                    .frame(width: 32, height: 32)
                                    .overlay {
                                        if tint == c {
                                            Image(systemName: "checkmark")
                                                .foregroundStyle(.white)
                                                .font(.caption.bold())
                                        }
                                    }
                                    .padding(2)
                                    .overlay {
                                        Circle().stroke(tint == c ? Color(hex: c) : .clear, lineWidth: 2)
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle(titlePrefix)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private var titlePrefix: String {
        switch mode {
        case .add: return "新建倒计时"
        case .edit: return "编辑"
        }
    }

    private func save() {
        let event: CountdownEvent
        switch mode {
        case .add:
            event = CountdownEvent(title: title, emoji: emoji, targetDate: targetDate, tint: tint)
        case .edit(let old):
            event = CountdownEvent(
                id: old.id,
                title: title,
                emoji: emoji,
                targetDate: targetDate,
                tint: tint,
                createdAt: old.createdAt
            )
        }
        onSave(event)
        dismiss()
    }
}
