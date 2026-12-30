import AppKit
import SwiftUI

enum NotebookTab: String, CaseIterable, Identifiable {
    case notes = "notes"
    case todos = "todos"
    case moodCalendar = "calendar"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .notes: return "便签"
        case .todos: return "待办事项"
        case .moodCalendar: return "心情月历"
        }
    }
}

struct NotebookView: View {
    @ObservedObject var store = DataStore.shared
    @State var selectedTab: NotebookTab
    @State private var selectedNoteId: UUID? = nil
    @State private var showHistorySidebar: Bool = true
    @State private var saveHint: String = "已自动保存"
    @State private var noteToDelete: BaconNote? = nil

    // Todo state
    @State private var todoScopeToday: Bool = true
    @State private var todoFilter: Int = 0 // 0=all, 1=undone, 2=done
    @State private var newTodoText: String = ""

    // Calendar state
    @State private var displayedMonth: Date = Date()
    @State private var selectedCalendarDayKey: String? = nil

    init(initialTab: NotebookTab = .notes, createFreshNote: Bool = false) {
        _selectedTab = State(initialValue: initialTab)
        if createFreshNote {
            let fresh = BaconNote()
            DataStore.shared.notes.insert(fresh, at: 0)
            DataStore.shared.saveNotes()
            _selectedNoteId = State(initialValue: fresh.id)
        } else {
            _selectedNoteId = State(initialValue: DataStore.shared.notes.first?.id)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top tab bar
            HStack(spacing: 8) {
                ForEach(NotebookTab.allCases) { tab in
                    Button(tab.title) {
                        selectedTab = tab
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: selectedTab == tab, compact: true))
                }
                Spacer()
                if selectedTab == .notes {
                    Button(showHistorySidebar ? "收起历史" : "历史") {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            showHistorySidebar.toggle()
                        }
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: false, compact: true))

                    Button("＋ 新建便签") {
                        createNewNote()
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: true, compact: true))
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(BaconThemeUI.surface)

            Divider()

            Group {
                switch selectedTab {
                case .notes:
                    notesTabView
                case .todos:
                    todosTabView
                case .moodCalendar:
                    moodCalendarTabView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(BaconThemeUI.canvas)
        }
        .frame(minWidth: 740, minHeight: 540)
        .alert("删除便签", isPresented: Binding(
            get: { noteToDelete != nil },
            set: { if !$0 { noteToDelete = nil } }
        )) {
            Button("取消", role: .cancel) { noteToDelete = nil }
            Button("删除", role: .destructive) {
                if let target = noteToDelete {
                    deleteNote(target)
                }
                noteToDelete = nil
            }
        } message: {
            Text("删除这张便签？独立待办和每日心情会保留。")
        }
    }

    // MARK: - 1. Sticky Notes Tab
    private var sortedNotes: [BaconNote] {
        store.notes.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned && !b.isPinned }
            return a.updatedAt > b.updatedAt
        }
    }

    private var activeNoteIndex: Int? {
        if let id = selectedNoteId, let idx = store.notes.firstIndex(where: { $0.id == id }) {
            return idx
        }
        if let first = sortedNotes.first, let idx = store.notes.firstIndex(where: { $0.id == first.id }) {
            return idx
        }
        return nil
    }

    private var notesTabView: some View {
        HStack(spacing: 0) {
            if showHistorySidebar {
                VStack(alignment: .leading, spacing: 0) {
                    if sortedNotes.isEmpty {
                        VStack(spacing: 8) {
                            Text("暂无便签")
                                .font(.system(size: 13))
                                .foregroundColor(BaconThemeUI.textSecondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 8) {
                                ForEach(sortedNotes) { note in
                                    noteSidebarCell(note)
                                }
                            }
                            .padding(12)
                        }
                    }
                }
                .frame(width: 224)
                .background(BaconThemeUI.surface.opacity(0.6))

                Divider()
            }

            if let idx = activeNoteIndex {
                noteEditorView(index: idx)
            } else {
                VStack(spacing: 14) {
                    if let img = AssetManager.shared.expressionImage(named: "画心心") {
                        Image(nsImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 110, height: 110)
                    }
                    Text("写下今天的一件小事吧")
                        .font(.system(size: 14))
                        .foregroundColor(BaconThemeUI.textSecondary)
                    Button("＋ 新建便签") { createNewNote() }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: true))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func noteSidebarCell(_ note: BaconNote) -> some View {
        let isSelected = (selectedNoteId == note.id) || (selectedNoteId == nil && sortedNotes.first?.id == note.id)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                if note.isPinned {
                    Text("📌").font(.system(size: 11))
                }
                Text(note.title.trimmingCharacters(in: .whitespaces).isEmpty ? "未命名便签" : note.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(BaconThemeUI.textPrimary)
                    .lineLimit(1)
                Spacer()
                if let m = note.mood {
                    Text(m.emojiFallback).font(.system(size: 12))
                }
            }
            if !note.body.isEmpty {
                Text(note.body.replacingOccurrences(of: "\n", with: " "))
                    .font(.system(size: 11.5))
                    .foregroundColor(BaconThemeUI.textSecondary)
                    .lineLimit(1)
            }
            Text(DateFormatting.ticketDateFormatter.string(from: note.updatedAt))
                .font(.system(size: 10.5))
                .foregroundColor(BaconThemeUI.textSecondary.opacity(0.8))
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(hex: note.colorHex).opacity(isSelected ? 1.0 : 0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isSelected ? BaconThemeUI.accentDeep : BaconThemeUI.border, lineWidth: isSelected ? 1.8 : 1)
                )
        )
        .onTapGesture {
            selectedNoteId = note.id
        }
    }

    @ViewBuilder
    private func noteEditorView(index: Int) -> some View {
        let noteBinding = Binding<BaconNote>(
            get: { store.notes[index] },
            set: { updated in
                var copy = updated
                copy.updatedAt = Date()
                store.notes[index] = copy
                saveHint = "正在保存…"
                store.saveNotes()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    saveHint = "已自动保存"
                }
            }
        )
        let note = store.notes[index]

        VStack(spacing: 0) {
            // Note paper canvas
            ZStack {
                NotePaperBackground(colorHex: note.colorHex, style: note.paperStyle)

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        TextField("便签标题", text: Binding(
                            get: { noteBinding.wrappedValue.title },
                            set: { var n = noteBinding.wrappedValue; n.title = $0; noteBinding.wrappedValue = n }
                        ))
                        .textFieldStyle(.plain)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(BaconThemeUI.textPrimary)

                        Spacer()

                        Button(note.isPinned ? "已置顶" : "置顶") {
                            var n = noteBinding.wrappedValue
                            n.isPinned.toggle()
                            noteBinding.wrappedValue = n
                        }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: note.isPinned, compact: true))

                        Button("删除") {
                            noteToDelete = note
                        }
                        .buttonStyle(MiniTextButtonStyle(destructive: true))
                    }

                    Text(DateFormatting.fullTimestampFormatter.string(from: note.updatedAt))
                        .font(.system(size: 11))
                        .foregroundColor(BaconThemeUI.textSecondary)

                    Divider().opacity(0.5)

                    TextEditor(text: Binding(
                        get: { noteBinding.wrappedValue.body },
                        set: { var n = noteBinding.wrappedValue; n.body = $0; noteBinding.wrappedValue = n }
                    ))
                    .font(.system(size: 14))
                    .foregroundColor(BaconThemeUI.textPrimary)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                }
                .padding(18)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(BaconThemeUI.border, lineWidth: 1))
            .padding(16)

            // Mood Selector for this note
            VStack(alignment: .leading, spacing: 6) {
                Text("这张便签的心情")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(BaconThemeUI.textSecondary)
                HStack(spacing: 6) {
                    ForEach(MoodKind.allCases) { mood in
                        let isSel = note.mood == mood
                        Button {
                            var n = noteBinding.wrappedValue
                            n.mood = (n.mood == mood) ? nil : mood
                            noteBinding.wrappedValue = n
                        } label: {
                            HStack(spacing: 4) {
                                if let img = AssetManager.shared.expressionImage(named: mood.expressionName, preferHD: false) {
                                    Image(nsImage: img)
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .frame(width: 20, height: 20)
                                }
                                Text(mood.title)
                                    .font(.system(size: 11))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(isSel ? BaconThemeUI.accent.opacity(0.65) : BaconThemeUI.card)
                                    .overlay(Capsule().stroke(isSel ? BaconThemeUI.accentDeep : BaconThemeUI.border, lineWidth: 1))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 10)

            Divider()

            // Bottom styling toolbar (color dots + paper style + save hint)
            HStack(spacing: 12) {
                HStack(spacing: 7) {
                    ForEach(BaconThemeUI.noteColors, id: \.self) { hex in
                        Button {
                            var n = noteBinding.wrappedValue
                            n.colorHex = hex
                            noteBinding.wrappedValue = n
                        } label: {
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 20, height: 20)
                                .overlay(
                                    Circle()
                                        .stroke(note.colorHex == hex ? BaconThemeUI.accentDeep : BaconThemeUI.border, lineWidth: note.colorHex == hex ? 2 : 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().frame(height: 18)

                Menu("纸张：\(note.paperStyle.title)") {
                    ForEach(NotePaperStyle.allCases) { ps in
                        Button(ps.title) {
                            var n = noteBinding.wrappedValue
                            n.paperStyle = ps
                            noteBinding.wrappedValue = n
                        }
                    }
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Spacer()

                Text(saveHint)
                    .font(.system(size: 11.5))
                    .foregroundColor(BaconThemeUI.textSecondary)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(BaconThemeUI.surface)
        }
    }

    private func createNewNote() {
        let fresh = BaconNote()
        store.notes.insert(fresh, at: 0)
        store.saveNotes()
        selectedNoteId = fresh.id
    }

    private func deleteNote(_ target: BaconNote) {
        store.notes.removeAll { $0.id == target.id }
        store.saveNotes()
        if selectedNoteId == target.id {
            selectedNoteId = sortedNotes.first?.id
        }
    }

    // MARK: - 2. Todos Tab (待办事项)
    private var todayKey: String { DateFormatting.dayKey(from: Date()) }

    private var scopedTodos: [BaconTodo] {
        let base = todoScopeToday ? store.todos.filter { $0.dateKey == todayKey } : store.todos
        switch todoFilter {
        case 1: return base.filter { !$0.isCompleted }
        case 2: return base.filter { $0.isCompleted }
        default: return base
        }
    }

    private var todosTabView: some View {
        let scopeAll = todoScopeToday ? store.todos.filter { $0.dateKey == todayKey } : store.todos
        let doneCount = scopeAll.filter(\.isCompleted).count

        return VStack(spacing: 14) {
            // Controls row
            HStack {
                HStack(spacing: 6) {
                    Button("今日待办") { todoScopeToday = true }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: todoScopeToday, compact: true))
                    Button("全部待办") { todoScopeToday = false }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: !todoScopeToday, compact: true))
                }

                Spacer()

                Picker("", selection: $todoFilter) {
                    Text("全部").tag(0)
                    Text("未完成").tag(1)
                    Text("已完成").tag(2)
                }
                .pickerStyle(.segmented)
                .frame(width: 210)

                Text("已完成 \(doneCount) / \(scopeAll.count)")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(BaconThemeUI.textSecondary)
            }

            // Add Todo input
            HStack(spacing: 10) {
                TextField("写下今天要完成的小事…", text: $newTodoText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(BaconThemeUI.card)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(BaconThemeUI.border, lineWidth: 1))
                    )
                    .onSubmit { addTodo() }

                Button("＋ 添加待办") { addTodo() }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: true))
            }

            if scopedTodos.isEmpty {
                VStack(spacing: 10) {
                    if let img = AssetManager.shared.expressionImage(named: "收到") {
                        Image(nsImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 96, height: 96)
                    }
                    Text(todoScopeToday && scopeAll.isEmpty ? "今天还没有待办事项" : "没有符合条件的待办")
                        .font(.system(size: 14))
                        .foregroundColor(BaconThemeUI.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(scopedTodos) { todo in
                            todoRow(todo)
                        }
                    }
                }
            }
        }
        .padding(20)
    }

    private func todoRow(_ todo: BaconTodo) -> some View {
        HStack(spacing: 10) {
            Button {
                if let idx = store.todos.firstIndex(where: { $0.id == todo.id }) {
                    store.todos[idx].isCompleted.toggle()
                    store.saveTodos()
                }
            } label: {
                Image(systemName: todo.isCompleted ? "checkmark.square.fill" : "square")
                    .font(.system(size: 18))
                    .foregroundColor(todo.isCompleted ? BaconThemeUI.accentDeep : BaconThemeUI.textSecondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(todo.title)
                    .font(.system(size: 14))
                    .strikethrough(todo.isCompleted)
                    .foregroundColor(todo.isCompleted ? BaconThemeUI.textSecondary : BaconThemeUI.textPrimary)
                if !todoScopeToday {
                    Text(todo.dateKey == todayKey ? "今天" : todo.dateKey)
                        .font(.system(size: 11))
                        .foregroundColor(BaconThemeUI.textSecondary)
                }
            }

            Spacer()

            if todo.dateKey != todayKey && !todo.isCompleted {
                Button("移到今天") {
                    if let idx = store.todos.firstIndex(where: { $0.id == todo.id }) {
                        store.todos[idx].dateKey = todayKey
                        store.saveTodos()
                    }
                }
                .buttonStyle(MiniTextButtonStyle())
            }

            Button("删除待办") {
                store.todos.removeAll { $0.id == todo.id }
                store.saveTodos()
            }
            .buttonStyle(MiniTextButtonStyle(destructive: true))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(BaconThemeUI.card)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(BaconThemeUI.border, lineWidth: 1))
        )
    }

    private func addTodo() {
        let trimmed = newTodoText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        store.todos.insert(BaconTodo(title: trimmed, dateKey: todayKey), at: 0)
        store.saveTodos()
        newTodoText = ""
    }

    // MARK: - 3. Mood Calendar Tab (心情月历)
    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2 // Monday
        return cal
    }

    private var displayedMonthKey: String {
        DateFormatting.monthKey(from: displayedMonth)
    }

    private func effectiveMood(for dayKey: String) -> (mood: MoodKind, isManual: Bool)? {
        if let manual = store.dayMoods[dayKey] {
            return (manual.mood, true)
        }
        let dayNotesWithMood = store.notes
            .filter { $0.createdDateKey == dayKey && $0.mood != nil }
            .sorted { $0.updatedAt > $1.updatedAt }
        if let latest = dayNotesWithMood.first, let m = latest.mood {
            return (m, false)
        }
        return nil
    }

    private func monthlyStats() -> (daysWithMood: Int, noteCount: Int, moodEventsCount: Int) {
        let monthPrefix = displayedMonthKey.replacingOccurrences(of: ".", with: "-") + "-"
        let monthNotes = store.notes.filter { $0.createdDateKey.hasPrefix(monthPrefix) }
        let noteMoods = monthNotes.filter { $0.mood != nil }
        let manualDayMoods = store.dayMoods.values.filter { $0.dateKey.hasPrefix(monthPrefix) }

        var distinctMoodDays = Set<String>()
        for n in noteMoods { distinctMoodDays.insert(n.createdDateKey) }
        for d in manualDayMoods { distinctMoodDays.insert(d.dateKey) }

        return (distinctMoodDays.count, monthNotes.count, noteMoods.count + manualDayMoods.count)
    }

    private var moodCalendarTabView: some View {
        let stats = monthlyStats()
        return HStack(spacing: 0) {
            VStack(spacing: 14) {
                // Month header
                HStack {
                    Button("‹") { shiftMonth(-1) }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: false, compact: true))
                    Text(monthTitle(displayedMonth))
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(BaconThemeUI.textPrimary)
                        .frame(minWidth: 120)
                    Button("›") { shiftMonth(1) }
                        .buttonStyle(BaconPillButtonStyle(isPrimary: false, compact: true))
                    Button("回到本月") {
                        displayedMonth = Date()
                    }
                    .buttonStyle(BaconPillButtonStyle(isPrimary: false, compact: true))
                    Spacer()
                    Text("本月记录  \(stats.daysWithMood) 天  ·  \(stats.noteCount) 张便签  ·  \(stats.moodEventsCount) 次心情")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(BaconThemeUI.textSecondary)
                }

                // Weekday headers (Mon..Sun)
                let weekdays = ["一", "二", "三", "四", "五", "六", "日"]
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                    ForEach(weekdays, id: \.self) { wd in
                        Text(wd)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(BaconThemeUI.textSecondary)
                    }
                }

                // Days Grid
                let cells = monthGridDates()
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                    ForEach(Array(cells.enumerated()), id: \.offset) { _, dateOpt in
                        if let date = dateOpt {
                            calendarDayCell(date)
                        } else {
                            Color.clear.frame(height: 58)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(18)
            .frame(maxWidth: .infinity)

            if let dayKey = selectedCalendarDayKey {
                Divider()
                dayDetailSidebar(dayKey: dayKey)
                    .frame(width: 260)
                    .background(BaconThemeUI.card)
            }
        }
    }

    private func calendarDayCell(_ date: Date) -> some View {
        let key = DateFormatting.dayKey(from: date)
        let dayNum = calendar.component(.day, from: date)
        let isTodayCell = (key == todayKey)
        let isSelected = (selectedCalendarDayKey == key)
        let eff = effectiveMood(for: key)

        return Button {
            selectedCalendarDayKey = key
        } label: {
            VStack(spacing: 3) {
                Text("\(dayNum)")
                    .font(.system(size: 11.5, weight: isTodayCell ? .bold : .medium))
                    .foregroundColor(isTodayCell ? BaconThemeUI.accentDeep : BaconThemeUI.textPrimary)

                if let mood = eff?.mood {
                    if let img = AssetManager.shared.expressionImage(named: mood.expressionName, preferHD: false) {
                        Image(nsImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 30, height: 30)
                    } else {
                        Text(mood.emojiFallback).font(.system(size: 18))
                    }
                } else {
                    Spacer(minLength: 26)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? BaconThemeUI.surface : (isTodayCell ? Color(hex: "#FFF1F3") : BaconThemeUI.card))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(isSelected ? BaconThemeUI.accentDeep : BaconThemeUI.border, lineWidth: isSelected ? 1.8 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func dayDetailSidebar(dayKey: String) -> some View {
        let eff = effectiveMood(for: dayKey)
        let manual = store.dayMoods[dayKey]?.mood
        let dayNotes = store.notes.filter { $0.createdDateKey == dayKey }.sorted { $0.updatedAt > $1.updatedAt }

        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(dayKey)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(BaconThemeUI.textPrimary)
                    Spacer()
                    Button("关闭") { selectedCalendarDayKey = nil }
                        .buttonStyle(MiniTextButtonStyle())
                }

                // Representative Mood status
                HStack(spacing: 8) {
                    if let eff = eff {
                        if let img = AssetManager.shared.expressionImage(named: eff.mood.expressionName, preferHD: false) {
                            Image(nsImage: img)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 36, height: 36)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("代表心情  \(eff.mood.title)")
                                .font(.system(size: 13.5, weight: .semibold))
                            Text(eff.isManual ? "手动指定" : "来自当天最新便签 · 自动")
                                .font(.system(size: 11))
                                .foregroundColor(BaconThemeUI.textSecondary)
                        }
                    } else {
                        Text("代表心情  尚未记录")
                            .font(.system(size: 13))
                            .foregroundColor(BaconThemeUI.textSecondary)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(BaconThemeUI.surface))

                // Independent mood picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("独立记录 · 再点一次可清除")
                        .font(.system(size: 11.5))
                        .foregroundColor(BaconThemeUI.textSecondary)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                        ForEach(MoodKind.allCases) { m in
                            let isManualPicked = (manual == m)
                            Button {
                                if manual == m {
                                    store.dayMoods.removeValue(forKey: dayKey)
                                } else {
                                    store.dayMoods[dayKey] = DayMoodEntry(dateKey: dayKey, mood: m, updatedAt: Date())
                                }
                                store.saveDayMoods()
                            } label: {
                                HStack(spacing: 4) {
                                    if let img = AssetManager.shared.expressionImage(named: m.expressionName, preferHD: false) {
                                        Image(nsImage: img)
                                            .resizable()
                                            .aspectRatio(contentMode: .fit)
                                            .frame(width: 20, height: 20)
                                    }
                                    Text(m.title).font(.system(size: 11.5))
                                    Spacer()
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(isManualPicked ? BaconThemeUI.accent.opacity(0.6) : BaconThemeUI.canvas)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(isManualPicked ? BaconThemeUI.accentDeep : BaconThemeUI.border, lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider()

                // Day notes list
                Text("当天便签（\(dayNotes.count)）")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(BaconThemeUI.textPrimary)

                if dayNotes.isEmpty {
                    Text("这一天没有写便签。")
                        .font(.system(size: 12))
                        .foregroundColor(BaconThemeUI.textSecondary)
                } else {
                    ForEach(dayNotes) { note in
                        Button {
                            selectedNoteId = note.id
                            selectedTab = .notes
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(note.title.isEmpty ? "未命名便签" : note.title)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundColor(BaconThemeUI.textPrimary)
                                if !note.body.isEmpty {
                                    Text(note.body)
                                        .font(.system(size: 11))
                                        .foregroundColor(BaconThemeUI.textSecondary)
                                        .lineLimit(2)
                                }
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: note.colorHex)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
    }

    private func shiftMonth(_ delta: Int) {
        if let next = calendar.date(byAdding: .month, value: delta, to: displayedMonth) {
            displayedMonth = next
        }
    }

    private func monthTitle(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy 年 M 月"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }

    private func monthGridDates() -> [Date?] {
        let comps = calendar.dateComponents([.year, .month], from: displayedMonth)
        guard let firstOfMonth = calendar.date(from: comps),
              let range = calendar.range(of: .day, in: .month, for: firstOfMonth) else {
            return []
        }
        // Monday=1 ... Sunday=7
        let weekday = calendar.component(.weekday, from: firstOfMonth)
        let leadingBlanks = (weekday + 5) % 7
        var list: [Date?] = Array(repeating: nil, count: leadingBlanks)
        for day in range {
            if let d = calendar.date(byAdding: .day, value: day - 1, to: firstOfMonth) {
                list.append(d)
            }
        }
        return list
    }
}

// MARK: - Paper Textures
private struct NotePaperBackground: View {
    let colorHex: String
    let style: NotePaperStyle

    var body: some View {
        ZStack {
            Color(hex: colorHex)

            switch style {
            case .solid:
                EmptyView()
            case .lined:
                Canvas { ctx, size in
                    let spacing: CGFloat = 28
                    var y: CGFloat = 86
                    while y < size.height - 16 {
                        var path = Path()
                        path.move(to: CGPoint(x: 18, y: y))
                        path.addLine(to: CGPoint(x: size.width - 18, y: y))
                        ctx.stroke(path, with: .color(Color(hex: "#60484A").opacity(0.12)), lineWidth: 1)
                        y += spacing
                    }
                }
            case .star:
                Canvas { ctx, size in
                    let stepX: CGFloat = 54
                    let stepY: CGFloat = 52
                    var row = 0
                    var y: CGFloat = 30
                    while y < size.height {
                        var x: CGFloat = row.isMultiple(of: 2) ? 26 : 52
                        while x < size.width {
                            let star = Text("✦").font(.system(size: 11)).foregroundColor(Color(hex: "#A65563").opacity(0.18))
                            ctx.draw(star, at: CGPoint(x: x, y: y))
                            x += stepX
                        }
                        y += stepY
                        row += 1
                    }
                }
            case .vintage:
                ZStack {
                    LinearGradient(
                        colors: [Color(hex: "#E6CFA9").opacity(0.28), Color.clear, Color(hex: "#C9A574").opacity(0.25)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color(hex: "#8A6542").opacity(0.25), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                        .padding(10)
                }
            }
        }
    }
}
