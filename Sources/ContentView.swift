import SwiftUI

@main
struct VintageJournalApp: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup { ContentView().environmentObject(store).tint(Theme.primary).preferredColorScheme(store.darkMode ? .dark : .light) }
    }
}

struct ContentView: View {
    @State private var tab = 0
    var body: some View {
        TabView(selection: $tab) {
            HomeView().tag(0).tabItem { Label("首页", systemImage: "house") }
            TemplatesView().tag(1).tabItem { Label("模板", systemImage: "square.grid.2x2") }
            CheckinView().tag(2).tabItem { Label("打卡", systemImage: "checkmark.circle") }
            DiscoverView().tag(3).tabItem { Label("发现", systemImage: "sparkles") }
            ProfileView().tag(4).tabItem { Label("我的", systemImage: "person.crop.circle") }
        }
        .animation(.easeInOut(duration: 0.25), value: tab)
    }
}

struct Header: View {
    let title: String; let sub: String; let icon: String
    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Theme.primary)
                .frame(width: 52, height: 52)
                .background(Theme.primarySoft)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                Text(sub).font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.sub)
            }
            Spacer()
        }
    }
}

struct SectionTitle: View {
    let title: String; var trailing: String = ""
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.system(size: 19, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
            Spacer()
            if !trailing.isEmpty {
                Text(trailing).font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.sub)
            }
        }
    }
}

// 手账页小样：纸面 + 胶带 + 标题线 + 内容线 + 自绘贴纸
struct JournalPagePreview: View {
    let paper: PaperKind
    let title: String
    let lines: [String]
    let sticker: String
    let colorIdx: Int
    var body: some View {
        ZStack(alignment: .topLeading) {
            PaperBackground(paper: paper)
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title).font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.ink).lineLimit(1)
                        Capsule().fill(Theme.primary.opacity(0.55)).frame(width: 34, height: 3)
                    }
                    Spacer()
                    StickerView(kind: normalizedSticker(sticker), color: Theme.color(colorIdx), size: 30)
                        .rotationEffect(.degrees(8))
                }
                ForEach(Array(lines.dropFirst().prefix(3).enumerated()), id: \.offset) { _, line in
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 2)
                            .stroke(Theme.sub.opacity(0.45), lineWidth: 1)
                            .frame(width: 10, height: 10)
                        Text(line).font(.system(size: 11, weight: .medium)).foregroundStyle(Theme.sub)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                HStack(spacing: 5) {
                    ForEach(0..<3, id: \.self) { i in
                        Capsule().fill(Theme.line).frame(height: 4)
                            .frame(maxWidth: i == 2 ? 40 : .infinity)
                    }
                }
            }
            .padding(14)
            RoundedRectangle(cornerRadius: 3)
                .fill(Theme.color(colorIdx).opacity(0.35))
                .frame(width: 54, height: 14)
                .rotationEffect(.degrees(-4))
                .offset(x: 18, y: -6)
        }
    }
}

struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var showNew = false
    @State private var newName = ""
    @State private var renaming: Journal?
    @State private var renameText = ""
    @State private var coverEditing: Journal?
    var dateText: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN"); f.dateFormat = "M月d日 EEEE"
        return f.string(from: Date())
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Header(title: "贴贴手账", sub: dateText + " · 记录今天的小事", icon: "book.closed.fill")
                    moodCard.appearIn(1)
                    HStack {
                        SectionTitle(title: "我的手账本", trailing: "\(store.journals.count) 本")
                        Button { withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { store.homeListLayout.toggle() } } label: {
                            Image(systemName: store.homeListLayout ? "square.grid.2x2.fill" : "list.bullet")
                                .font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.primary)
                                .frame(width: 36, height: 36).background(Theme.primarySoft).clipShape(Circle())
                        }
                        .accessibilityLabel(store.homeListLayout ? "切换网格" : "切换列表")
                    }
                    if store.homeListLayout {
                        VStack(spacing: 12) {
                            ForEach(Array(store.journals.enumerated()), id: \.element.id) { idx, j in
                                journalRow(j, idx: idx).appearIn(idx + 2)
                            }
                        }
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                            ForEach(Array(store.journals.enumerated()), id: \.element.id) { idx, j in
                                journalCard(j, idx: idx).appearIn(idx + 2).scrollTransition { content, phase in content.opacity(phase.isIdentity ? 1 : 0.75).scaleEffect(phase.isIdentity ? 1 : 0.97) }
                            }
                        }
                    }
                    Button { newName = ""; showNew = true } label: {
                        Label("新建手账本", systemImage: "plus")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .frame(maxWidth: .infinity).frame(height: 52)
                            .foregroundStyle(.white).background(Theme.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }.buttonStyle(PressableStyle())
                }
                .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 96)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
            .alert("新建手账本", isPresented: $showNew) {
                TextField("本子名，比如：快乐日常", text: $newName)
                Button("取消", role: .cancel) {}
                Button("创建") {
                    var j = Journal(title: newName.isEmpty ? "快乐日常" : newName)
                    let covers = ["flower", "heart", "star", "cloud", "sun", "cat"]
                    j.coverEmoji = covers[store.journals.count % covers.count]
                    j.coverIdx = store.journals.count % 7
                    var pg = JournalPage()
                    pg.paper = [.plain, .lined, .pink, .grid, .dots][store.journals.count % 5]
                    j.pages = [pg, JournalPage()]
                    j.coverPattern = store.journals.count % 5
                    j.coverTitleStyle = 0
                    store.add(j)
                }
            }
            .sheet(item: $coverEditing) { j in CoverEditSheet(journal: store.binding(for: j.id)) }
            .alert("重命名", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("本子名", text: $renameText)
                Button("取消", role: .cancel) { renaming = nil }
                Button("保存") { if let r = renaming { store.rename(r.id, renameText) }; renaming = nil }
            }
        }
    }
    var moodCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("今天心情怎么样").font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                Spacer()
                if let m = store.moods[dayKey(Date())], let i = Int(m), moodLabels.indices.contains(i) {
                    Text(moodLabels[i]).font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.primary)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Theme.primarySoft).clipShape(Capsule())
                }
            }
            HStack(spacing: 4) {
                ForEach(0..<8, id: \.self) { i in
                    Button { withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { store.setMood("\(i)") } } label: {
                        VStack(spacing: 5) {
                            MoodFace(index: i, size: 38, selected: store.moods[dayKey(Date())] == "\(i)")
                                .scaleEffect(store.moods[dayKey(Date())] == "\(i)" ? 1.15 : 1)
                                .animation(.spring(response: 0.4, dampingFraction: 0.55), value: store.moods[dayKey(Date())])
                            Text(moodLabels[i]).font(.system(size: 10, weight: .medium))
                                .foregroundStyle(store.moods[dayKey(Date())] == "\(i)" ? Theme.primary : Theme.sub)
                        }.frame(maxWidth: .infinity)
                    }
                    .accessibilityLabel(moodLabels[i])
                }
            }
        }
        .padding(16).cardStyle(radius: 20)
    }
    func journalCard(_ j: Journal, idx: Int) -> some View {
        NavigationLink { JournalPreviewView(journal: store.binding(for: j.id)) } label: {
            VStack(alignment: .leading, spacing: 10) {
                CoverView(journal: j)
                    .aspectRatio(0.82, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))
                Text(j.title).font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink).lineLimit(1)
                Text("共 \(j.pages.count) 页 · \(j.updated.formatted(date: .abbreviated, time: .shortened))")
                    .font(.system(size: 11)).foregroundStyle(Theme.sub).lineLimit(1)
            }
            .padding(12).cardStyle(radius: 20)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button { renaming = j; renameText = j.title } label: { Label("重命名", systemImage: "pencil") }
            Button { coverEditing = j } label: { Label("自定义封面", systemImage: "paintpalette.fill") }
            Button(role: .destructive) { store.delete(j.id) } label: { Label("删除", systemImage: "trash") }
        }
    }
}

extension HomeView {
    func journalRow(_ j: Journal, idx: Int) -> some View {
        NavigationLink { JournalPreviewView(journal: store.binding(for: j.id)) } label: {
            HStack(spacing: 14) {
                CoverView(journal: j)
                    .frame(width: 64, height: 78)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                VStack(alignment: .leading, spacing: 5) {
                    Text(j.title).font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.ink).lineLimit(1)
                    Text("共 \(j.pages.count) 页").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.primary)
                    Text(j.updated.formatted(date: .abbreviated, time: .shortened))
                        .font(.system(size: 11)).foregroundStyle(Theme.sub)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.line)
            }
            .padding(12).cardStyle(radius: 20)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button { renaming = j; renameText = j.title } label: { Label("重命名", systemImage: "pencil") }
            Button { coverEditing = j } label: { Label("自定义封面", systemImage: "paintpalette.fill") }
            Button(role: .destructive) { store.delete(j.id) } label: { Label("删除", systemImage: "trash") }
        }
    }
}

struct TemplatesView: View {
    @EnvironmentObject var store: Store
    @State private var category = "全部"
    @State private var query = ""
    @State private var applied: Journal?
    @Namespace private var chipNS
    let cats = ["全部", "日常记录", "周计划", "旅行手账", "读书笔记", "美食打卡", "情绪日记", "节日主题"]
    var filtered: [TemplateItem] {
        Store.templates.filter { (category == "全部" || $0.category == category) && (query.isEmpty || $0.name.contains(query) || $0.desc.contains(query)) }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Header(title: "模板中心", sub: "一键套用 · 自由编辑", icon: "square.grid.2x2.fill")
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass").foregroundStyle(Theme.sub)
                        TextField("搜索模板", text: $query).font(.system(size: 15)).foregroundStyle(Theme.ink)
                        if !query.isEmpty {
                            Button { query = "" } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.sub.opacity(0.6))
                            }
                        }
                    }
                    .padding(.horizontal, 14).frame(height: 48).cardStyle(radius: 14)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(cats, id: \.self) { c in
                                Button(c) { withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { category = c } }
                                    .font(.system(size: 13, weight: .semibold))
                                    .padding(.horizontal, 14).frame(height: 36)
                                    .foregroundStyle(category == c ? .white : Theme.ink)
                                    .background { if category == c { Capsule().fill(Theme.primary).matchedGeometryEffect(id: "chip", in: chipNS) } else { Capsule().fill(Theme.card) } }
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(category == c ? Theme.primary : Theme.line, lineWidth: 1))
                                    .scaleEffect(category == c ? 1.04 : 1)
                                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: category)
                            }
                        }.padding(.vertical, 2)
                    }
                    SectionTitle(title: category == "全部" ? "全部模板" : category, trailing: "\(filtered.count) 个")
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { idx, t in templateCard(t).appearIn(idx + 2).scrollTransition { content, phase in content.opacity(phase.isIdentity ? 1 : 0.75).scaleEffect(phase.isIdentity ? 1 : 0.97) } }
                    }
                    if filtered.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "magnifyingglass").font(.system(size: 26)).foregroundStyle(Theme.sub)
                            Text("没有找到这样的模板").font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.sub)
                        }.frame(maxWidth: .infinity).padding(.vertical, 36)
                    }
                }
                .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 96)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
            .animation(.easeInOut(duration: 0.25), value: category)
            .navigationDestination(item: $applied) { j in JournalPreviewView(journal: store.binding(for: j.id)) }
        }
    }
    func templateCard(_ t: TemplateItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            JournalPagePreview(paper: t.paper, title: t.lines.first ?? t.name,
                               lines: t.lines, sticker: t.emoji, colorIdx: t.colorIdx)
                .aspectRatio(0.82, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(t.name).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                Spacer()
                Text(t.free ? "免费" : "会员")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(t.free ? Theme.sage : Theme.sub)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .overlay(Capsule().stroke(t.free ? Theme.sage.opacity(0.5) : Theme.line, lineWidth: 1))
                    .clipShape(Capsule())
            }
            Text("\(t.category) · \(t.users) 人在用").font(.system(size: 11)).foregroundStyle(Theme.sub)
            Button { applied = store.applyTemplate(t) } label: {
                Label("套用这个模板", systemImage: "wand.and.stars")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .frame(maxWidth: .infinity).frame(height: 42)
                    .foregroundStyle(.white).background(Theme.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }.buttonStyle(PressableStyle())
        }
        .padding(12).cardStyle(radius: 20)
    }
}

struct CheckinView: View {
    @EnvironmentObject var store: Store
    @State private var showAdd = false
    @State private var habitName = ""
    @State private var habitIcon = "star.fill"
    @State private var showIcons = false
    let habitIcons = ["star.fill", "drop.fill", "figure.run", "book.fill", "moon.fill",
                      "leaf.fill", "dumbbell.fill", "music.note", "pencil", "sun.max.fill"]
    var monthDays: [Date?] {
        let cal = Calendar.current
        let now = Date()
        let comps = cal.dateComponents([.year, .month], from: now)
        let first = cal.date(from: comps) ?? now
        let range = cal.range(of: .day, in: .month, for: now) ?? 1..<31
        let weekday = cal.component(.weekday, from: first)
        var days: [Date?] = Array(repeating: nil, count: weekday - 1)
        for d in range { days.append(cal.date(byAdding: .day, value: d - 1, to: first)) }
        return days
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Header(title: "打卡", sub: "心情日历 · 习惯养成", icon: "checkmark.circle.fill")
                    moodCalendar.appearIn(1)
                    habitsSection.appearIn(2)
                }
                .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 96)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
            .alert("新建习惯", isPresented: $showAdd) {
                TextField("习惯名，比如：早睡", text: $habitName)
                Button("取消", role: .cancel) {}
                Button("添加") {
                    if !habitName.isEmpty { store.habits.append(Habit(name: habitName, emoji: habitIcon)) }
                }
            }
        }
    }
    var moodCalendar: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitle(title: "本月心情日历", trailing: "已记录 \(store.moods.count) 天")
            HStack(spacing: 4) {
                ForEach(0..<8, id: \.self) { i in
                    Button { withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { store.setMood("\(i)") } } label: {
                        VStack(spacing: 4) {
                            MoodFace(index: i, size: 36, selected: store.moods[dayKey(Date())] == "\(i)")
                            Text(moodLabels[i]).font(.system(size: 10, weight: .medium))
                                .foregroundStyle(store.moods[dayKey(Date())] == "\(i)" ? Theme.primary : Theme.sub)
                        }.frame(maxWidth: .infinity)
                    }
                }
            }
            Divider().overlay(Theme.line)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 8) {
                ForEach(["日", "一", "二", "三", "四", "五", "六"], id: \.self) { w in
                    Text(w).font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.sub)
                }
                ForEach(Array(monthDays.enumerated()), id: \.offset) { _, day in
                    if let day {
                        VStack(spacing: 2) {
                            if let m = store.moods[dayKey(day)], let i = Int(m) {
                                MoodFace(index: i, size: 24, selected: false)
                            } else {
                                Circle().stroke(Theme.line, lineWidth: 1).frame(width: 24, height: 24)
                            }
                            Text("\(Calendar.current.component(.day, from: day))")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(dayKey(day) == dayKey(Date()) ? Theme.primary : Theme.sub)
                        }
                        .frame(height: 46)
                        .background(dayKey(day) == dayKey(Date()) ? Theme.primarySoft : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else { Color.clear.frame(height: 46) }
                }
            }
        }
        .padding(16).cardStyle(radius: 20)
    }
    var habitsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                SectionTitle(title: "习惯打卡")
                Button { habitName = ""; showAdd = true } label: {
                    Label("加习惯", systemImage: "plus")
                        .font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.primary)
                        .padding(.horizontal, 12).frame(height: 32)
                        .background(Theme.primarySoft).clipShape(Capsule())
                }
            }
            Button { withAnimation(.easeInOut(duration: 0.25)) { showIcons.toggle() } } label: {
                HStack(spacing: 6) {
                    Image(systemName: habitIcon).foregroundStyle(Theme.primary)
                    Text("新习惯图标").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.sub)
                    Image(systemName: showIcons ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.sub)
                }
            }
            if showIcons {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(habitIcons, id: \.self) { icon in
                        Button { habitIcon = icon } label: {
                            Image(systemName: icon).font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(habitIcon == icon ? .white : Theme.ink)
                                .frame(width: 44, height: 44)
                                .background(habitIcon == icon ? Theme.primary : Theme.cream)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Theme.line, lineWidth: habitIcon == icon ? 0 : 1))
                        }
                    }
                }
            }
            }
            ForEach(Array(store.habits.enumerated()), id: \.element.id) { idx, h in habitRow(h, idx: idx) }
            if store.habits.isEmpty {
                Text("还没有习惯，点右上角加一个吧").font(.system(size: 14)).foregroundStyle(Theme.sub)
            }
        }
        .padding(16).cardStyle(radius: 20)
    }
    func habitRow(_ h: Habit, idx: Int) -> some View {
        let done = h.doneDates.contains(dayKey(Date()))
        return HStack(spacing: 12) {
            Image(systemName: h.emoji.contains(".") ? h.emoji : "star.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(done ? .white : Theme.primary)
                .frame(width: 48, height: 48)
                .background(done ? Theme.primary : Theme.primarySoft)
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(h.name).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                Text("连续 \(h.streak()) 天 · 共 \(h.doneDates.count) 次")
                    .font(.system(size: 12)).foregroundStyle(Theme.sub)
            }
            Spacer()
            Button { withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { store.toggleHabit(h.id) } } label: {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 30))
                    .foregroundStyle(done ? Theme.primary : Theme.line)
                    .scaleEffect(done ? 1.12 : 1)
                    .symbolEffect(.bounce, value: done)
            }
            .accessibilityLabel(done ? "取消打卡" : "打卡")
        }
        .padding(12)
        .background(done ? Theme.primarySoft.opacity(0.6) : Theme.cream)
        .animation(.easeInOut(duration: 0.25), value: done)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
        .contextMenu {
            Button(role: .destructive) { store.habits.removeAll { $0.id == h.id } } label: {
                Label("删除习惯", systemImage: "trash")
            }
        }
    }
}

struct DiscoverView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Header(title: "发现", sub: "看看大家的手账灵感", icon: "sparkles")
                    ForEach(Array(Store.posts.enumerated()), id: \.element.id) { idx, p in postCard(p).appearIn(idx + 1).scrollTransition { content, phase in content.opacity(phase.isIdentity ? 1 : 0.8).offset(y: phase.isIdentity ? 0 : 10) } }
                }
                .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 96)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }
    func postCard(_ p: DiscoverPost) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            JournalPagePreview(paper: [.pink, .dots, .lemon, .sky, .lilac, .hearts][p.colorIdx % 6],
                               title: p.title,
                               lines: [p.title, "贴纸和照片拼贴", "写下今天的故事", "留一页给明天"],
                               sticker: p.emoji, colorIdx: p.colorIdx)
                .aspectRatio(1.35, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))
            Text(p.title).font(.system(size: 18, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
            Text(p.body).font(.system(size: 14)).foregroundStyle(Theme.sub).lineSpacing(4).lineLimit(2)
            Divider().overlay(Theme.line)
            HStack(spacing: 20) {
                HStack(spacing: 8) {
                    Circle().fill(Theme.primarySoft).frame(width: 32, height: 32)
                        .overlay(Text(String(p.author.prefix(1)))
                            .font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(Theme.primary))
                    Text(p.author).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.ink)
                }
                Spacer()
                Button {
                    if store.liked.contains(p.id) { store.liked.remove(p.id) } else { store.liked.insert(p.id) }
                } label: {
                    Label("\(p.likes + (store.liked.contains(p.id) ? 1 : 0))",
                          systemImage: store.liked.contains(p.id) ? "heart.fill" : "heart")
                        .foregroundStyle(store.liked.contains(p.id) ? Theme.primary : Theme.sub)
                        .scaleEffect(store.liked.contains(p.id) ? 1.12 : 1)
                        .symbolEffect(.bounce, value: store.liked.contains(p.id))
                }
                Button {
                    if store.faved.contains(p.id) { store.faved.remove(p.id) } else { store.faved.insert(p.id) }
                } label: {
                    Image(systemName: store.faved.contains(p.id) ? "bookmark.fill" : "bookmark")
                        .foregroundStyle(store.faved.contains(p.id) ? Theme.primary : Theme.sub)
                }
            }
            .font(.system(size: 14, weight: .semibold))
        }
        .padding(14).cardStyle(radius: 20)
    }
}

struct ProfileView: View {
    @EnvironmentObject var store: Store
    @State private var editingName = false
    @State private var nameText = ""
    var bestStreak: Int { store.habits.map { $0.streak() }.max() ?? 0 }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Header(title: "我的", sub: "记录让生活发光", icon: "person.crop.circle.fill")
                    HStack(spacing: 14) {
                        Circle().fill(Theme.primarySoft).frame(width: 64, height: 64)
                            .overlay(Text(String(store.nickname.prefix(1)))
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.primary))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(store.nickname).font(.system(size: 20, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                            Text("手账小达人 · 坚持记录中").font(.system(size: 12)).foregroundStyle(Theme.sub)
                        }
                        Spacer()
                        Button("改名") { nameText = store.nickname; editingName = true }
                            .font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.primary)
                            .padding(.horizontal, 14).frame(height: 34)
                            .background(Theme.primarySoft).clipShape(Capsule())
                    }
                    .padding(16).cardStyle(radius: 20)
                    SectionTitle(title: "我的记录")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                        statCard("book.closed.fill", "手账本", "\(store.journals.count) 本")
                        statCard("face.smiling.fill", "心情记录", "\(store.moods.count) 天")
                        statCard("flame.fill", "最长连续打卡", "\(bestStreak) 天")
                        statCard("bookmark.fill", "收藏", "\(store.faved.count) 篇")
                        statCard("heart.fill", "点赞", "\(store.liked.count) 篇")
                        statCard("checkmark.circle.fill", "习惯", "\(store.habits.count) 个")
                    }
                    SectionTitle(title: "个性化")
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("主题色 · \(Theme.themeNames[abs(store.themeIdx) % Theme.themeNames.count])")
                                .font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(Array(Theme.themeColors.enumerated()), id: \.offset) { idx, c in
                                        Button { withAnimation { store.themeIdx = idx } } label: {
                                            Circle().fill(c).frame(width: 38, height: 38)
                                                .overlay(Circle().stroke(Theme.ink.opacity(store.themeIdx == idx ? 0.55 : 0), lineWidth: 2.5))
                                                .scaleEffect(store.themeIdx == idx ? 1.12 : 1)
                                        }
                                        .accessibilityLabel(Theme.themeNames[idx])
                                    }
                                }.padding(.vertical, 2)
                            }
                        }
                        Divider().overlay(Theme.line)
                        Toggle(isOn: $store.darkMode) {
                            Label("深色模式", systemImage: "moon.fill")
                                .font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink)
                        }.tint(Theme.primary)
                        Divider().overlay(Theme.line)
                        HStack {
                            Label("首页布局", systemImage: "square.grid.2x2.fill")
                                .font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink)
                            Spacer()
                            Picker("首页布局", selection: $store.homeListLayout) {
                                Text("网格").tag(false)
                                Text("列表").tag(true)
                            }.pickerStyle(.segmented).frame(width: 150)
                        }
                    }
                    .padding(16).cardStyle(radius: 20)
                    VStack(spacing: 0) {
                        row("internaldrive.fill", "本地存储", "已保存在本机")
                        Divider().overlay(Theme.line).padding(.leading, 52)
                        row("icloud.fill", "云同步", "未开启")
                        Divider().overlay(Theme.line).padding(.leading, 52)
                        row("crown.fill", "会员", "敬请期待")
                        Divider().overlay(Theme.line).padding(.leading, 52)
                        row("info.circle.fill", "关于贴贴手账", "v4.0")
                    }
                    .padding(.vertical, 6).cardStyle(radius: 20)
                }
                .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 96)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
            .alert("昵称", isPresented: $editingName) {
                TextField("昵称", text: $nameText)
                Button("取消", role: .cancel) {}
                Button("保存") { if !nameText.isEmpty { store.nickname = nameText } }
            }
        }
    }
    func statCard(_ icon: String, _ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundStyle(Theme.primary)
                .frame(width: 34, height: 34).background(Theme.primarySoft)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            Text(value).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
            Text(title).font(.system(size: 12)).foregroundStyle(Theme.sub)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12).cardStyle(radius: 18)
    }
    func row(_ icon: String, _ title: String, _ value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.primary)
                .frame(width: 36, height: 36).background(Theme.primarySoft)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(title).font(.system(size: 15, weight: .medium)).foregroundStyle(Theme.ink)
            Spacer()
            Text(value).font(.system(size: 12)).foregroundStyle(Theme.sub)
            Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.line)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }
}
