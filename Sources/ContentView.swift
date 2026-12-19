import SwiftUI

@main
struct VintageJournalApp: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup { ContentView().environmentObject(store).tint(Theme.pink) }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView().tabItem { Label("首页", systemImage: "house.fill") }
            TemplatesView().tabItem { Label("模板", systemImage: "square.grid.2x2.fill") }
            CheckinView().tabItem { Label("打卡", systemImage: "checkmark.seal.fill") }
            DiscoverView().tabItem { Label("发现", systemImage: "sparkles") }
            ProfileView().tabItem { Label("我的", systemImage: "person.crop.circle.fill") }
        }
    }
}

struct Header: View {
    let title: String; let sub: String; let emoji: String
    var body: some View {
        HStack(spacing: 12) {
            Text(emoji).font(.system(size: 38))
                .frame(width: 60, height: 60)
                .background(Theme.softColor(0)).clipShape(Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(cuteFont(28)).foregroundStyle(Theme.ink)
                Text(sub).font(.system(size: 13, weight: .medium)).foregroundStyle(Theme.sub)
            }
            Spacer()
        }
    }
}

let moodOptions = ["😄", "🥰", "😌", "😐", "🥱", "😢", "😤", "🤩"]

struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var showNew = false
    @State private var newName = ""
    @State private var renaming: Journal?
    @State private var renameText = ""
    var dateText: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN"); f.dateFormat = "M月d日 EEEE"
        return f.string(from: Date())
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Header(title: "贴贴手账", sub: dateText + " · 今天也要开心", emoji: "🌈")
                    moodCard
                    HStack {
                        Text("我的手账本").font(cuteFont(20)).foregroundStyle(Theme.ink)
                        Spacer()
                        Text("\(store.journals.count) 本").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.sub)
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                        ForEach(Array(store.journals.enumerated()), id: \.element.id) { idx, j in
                            journalCard(j, idx: idx)
                        }
                    }
                    Button { newName = ""; showNew = true } label: {
                        Label("新建手账本", systemImage: "plus.circle.fill")
                            .font(cuteFont(17)).frame(maxWidth: .infinity).frame(height: 54)
                            .foregroundStyle(.white)
                            .background(Theme.pink)
                            .clipShape(RoundedRectangle(cornerRadius: 27))
                            .shadow(color: Theme.pink.opacity(0.35), radius: 10, y: 5)
                    }
                }
                .padding(18)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
            .alert("新建手账本", isPresented: $showNew) {
                TextField("本子名，比如：快乐日常", text: $newName)
                Button("取消", role: .cancel) {}
                Button("创建") {
                    var j = Journal(title: newName.isEmpty ? "快乐日常" : newName)
                    let emojis = ["🌸", "🍓", "⭐", "🐱", "🍰", "🌈"]
                    j.coverEmoji = emojis[store.journals.count % emojis.count]
                    j.coverIdx = store.journals.count % Theme.soft.count
                    j.paper = PaperKind.allCases[store.journals.count % PaperKind.allCases.count]
                    store.add(j)
                }
            }
            .alert("重命名", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("本子名", text: $renameText)
                Button("取消", role: .cancel) { renaming = nil }
                Button("保存") { if let r = renaming { store.rename(r.id, renameText) }; renaming = nil }
            }
        }
    }
    var moodCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("今天心情怎么样？").font(cuteFont(17)).foregroundStyle(Theme.ink)
            HStack(spacing: 6) {
                ForEach(moodOptions, id: \.self) { m in
                    Button { store.setMood(m) } label: {
                        Text(m).font(.system(size: 26))
                            .frame(maxWidth: .infinity).frame(height: 48)
                            .background(store.moods[dayKey(Date())] == m ? Theme.softColor(2) : Theme.cream)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(store.moods[dayKey(Date())] == m ? Theme.yellow : Color.clear, lineWidth: 2.5))
                    }
                }
            }
        }
        .padding(16).cardStyle()
    }
    func journalCard(_ j: Journal, idx: Int) -> some View {
        NavigationLink { EditorView(journal: store.binding(for: j.id)) } label: {
            VStack(alignment: .leading, spacing: 8) {
                ZStack {
                    Theme.softColor(j.coverIdx ?? idx)
                    VStack(spacing: 8) {
                        Text(j.coverEmoji ?? "📔").font(.system(size: 46))
                        Text(j.title).font(cuteFont(16)).foregroundStyle(Theme.ink)
                            .lineLimit(2).multilineTextAlignment(.center)
                        Text("\(j.elements.count) 个元素").font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.sub)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Color.white.opacity(0.8)).clipShape(Capsule())
                    }.padding(12)
                }
                .aspectRatio(0.78, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                Text(j.title).font(cuteFont(15)).foregroundStyle(Theme.ink).lineLimit(1)
                Text(j.updated.formatted(date: .abbreviated, time: .shortened))
                    .font(.system(size: 11)).foregroundStyle(Theme.sub)
            }
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button { renaming = j; renameText = j.title } label: { Label("重命名", systemImage: "pencil") }
            Button(role: .destructive) { store.delete(j.id) } label: { Label("删除", systemImage: "trash") }
        }
    }
}

struct TemplatesView: View {
    @EnvironmentObject var store: Store
    @State private var category = "全部"
    @State private var query = ""
    @State private var applied: Journal?
    let cats = ["全部", "日常记录", "周计划", "旅行手账", "读书笔记", "美食打卡", "情绪日记", "节日主题"]
    var filtered: [TemplateItem] {
        Store.templates.filter { (category == "全部" || $0.category == category) && (query.isEmpty || $0.name.contains(query) || $0.desc.contains(query)) }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Header(title: "模板中心", sub: "一键套用 · 自由编辑", emoji: "🎨")
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").foregroundStyle(Theme.pink)
                        TextField("搜索模板", text: $query).font(.system(size: 15))
                    }
                    .padding(14).cardStyle(radius: 24)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(cats, id: \.self) { c in
                                Button(c) { category = c }
                                    .font(.system(size: 13, weight: .bold)).padding(.horizontal, 14).frame(height: 36)
                                    .foregroundStyle(category == c ? .white : Theme.ink)
                                    .background(category == c ? Theme.pink : Color.white)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                        ForEach(filtered) { t in templateCard(t) }
                    }
                    if filtered.isEmpty { Text("没有找到这样的模板 🥺").font(cuteFont(15)).foregroundStyle(Theme.sub) }
                }
                .padding(18)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
            .navigationDestination(item: $applied) { j in EditorView(journal: store.binding(for: j.id)) }
        }
    }
    func templateCard(_ t: TemplateItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                Theme.softColor(t.colorIdx)
                VStack(spacing: 6) {
                    Text(t.emoji).font(.system(size: 42))
                    Text(t.lines.first ?? t.name).font(cuteFont(15)).foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                    Text(t.desc).font(.system(size: 11)).foregroundStyle(Theme.sub)
                        .multilineTextAlignment(.center)
                }.padding(12)
            }
            .aspectRatio(0.78, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            HStack {
                Text(t.name).font(cuteFont(15)).foregroundStyle(Theme.ink)
                Spacer()
                Text(t.free ? "免费" : "会员").font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white).padding(.horizontal, 8).padding(.vertical, 3)
                    .background(t.free ? Theme.green : Theme.yellow).clipShape(Capsule())
            }
            Text("\(t.category) · \(t.users) 人在用").font(.system(size: 11)).foregroundStyle(Theme.sub)
            Button("套用这个 ✨") { applied = store.applyTemplate(t) }
                .font(cuteFont(14)).frame(maxWidth: .infinity).frame(height: 42)
                .foregroundStyle(.white).background(Theme.color(t.colorIdx))
                .clipShape(RoundedRectangle(cornerRadius: 21))
        }
        .padding(12).cardStyle()
    }
}

struct CheckinView: View {
    @EnvironmentObject var store: Store
    @State private var showAdd = false
    @State private var habitName = ""
    @State private var habitEmoji = "⭐"
    let habitEmojis = ["⭐", "💧", "🏃", "📖", "🧘", "🥗", "💪", "🎸", "✍️", "🌙"]
    var monthDays: [Date?] {
        let cal = Calendar.current
        let now = Date()
        let comps = cal.dateComponents([.year, .month], from: now)
        let first = cal.date(from: comps) ?? now
        let range = cal.range(of: .day, in: .month, for: now) ?? 1..<31
        let weekday = cal.component(.weekday, from: first)
        var days: [Date?] = Array(repeating: nil, count: weekday - 1)
        for d in range {
            days.append(cal.date(byAdding: .day, value: d - 1, to: first))
        }
        return days
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Header(title: "打卡", sub: "心情日历 · 习惯养成", emoji: "🏆")
                    moodCalendar
                    habitsSection
                }
                .padding(18)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
            .alert("新建习惯", isPresented: $showAdd) {
                TextField("习惯名，比如：早睡", text: $habitName)
                Button("取消", role: .cancel) {}
                Button("添加") {
                    if !habitName.isEmpty { store.habits.append(Habit(name: habitName, emoji: habitEmoji)) }
                }
            }
        }
    }
    var moodCalendar: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("本月心情日历").font(cuteFont(18)).foregroundStyle(Theme.ink)
            HStack(spacing: 6) {
                ForEach(moodOptions, id: \.self) { m in
                    Button { store.setMood(m) } label: {
                        Text(m).font(.system(size: 24)).frame(maxWidth: .infinity).frame(height: 44)
                            .background(store.moods[dayKey(Date())] == m ? Theme.softColor(2) : Theme.cream)
                            .clipShape(Circle())
                    }
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 8) {
                ForEach(["日", "一", "二", "三", "四", "五", "六"], id: \.self) { w in
                    Text(w).font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.sub)
                }
                ForEach(Array(monthDays.enumerated()), id: \.offset) { _, day in
                    if let day {
                        VStack(spacing: 1) {
                            Text(store.moods[dayKey(day)] ?? "·").font(.system(size: 17))
                            Text("\(Calendar.current.component(.day, from: day))")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(dayKey(day) == dayKey(Date()) ? Theme.pink : Theme.sub)
                        }
                        .frame(height: 42)
                        .background(dayKey(day) == dayKey(Date()) ? Theme.softColor(0) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        Color.clear.frame(height: 42)
                    }
                }
            }
            Text("已记录 \(store.moods.count) 天心情").font(.system(size: 12)).foregroundStyle(Theme.sub)
        }
        .padding(16).cardStyle()
    }
    var habitsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("习惯打卡").font(cuteFont(18)).foregroundStyle(Theme.ink)
                Spacer()
                Button { habitName = ""; showAdd = true } label: {
                    Label("加习惯", systemImage: "plus.circle.fill").font(cuteFont(14)).foregroundStyle(Theme.pink)
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(habitEmojis, id: \.self) { e in
                        Button { habitEmoji = e } label: {
                            Text(e).font(.system(size: 22)).frame(width: 42, height: 42)
                                .background(habitEmoji == e ? Theme.softColor(2) : Theme.cream)
                                .clipShape(Circle())
                        }
                    }
                }
            }
            ForEach(Array(store.habits.enumerated()), id: \.element.id) { idx, h in
                habitRow(h, idx: idx)
            }
            if store.habits.isEmpty { Text("还没有习惯，点右上角加一个吧 🌱").foregroundStyle(Theme.sub) }
        }
        .padding(16).cardStyle()
    }
    func habitRow(_ h: Habit, idx: Int) -> some View {
        let done = h.doneDates.contains(dayKey(Date()))
        return HStack(spacing: 12) {
            Text(h.emoji).font(.system(size: 26)).frame(width: 50, height: 50)
                .background(Theme.softColor(idx)).clipShape(Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(h.name).font(cuteFont(16)).foregroundStyle(Theme.ink)
                Text("连续 \(h.streak()) 天 · 共 \(h.doneDates.count) 次")
                    .font(.system(size: 12)).foregroundStyle(Theme.sub)
            }
            Spacer()
            Button { store.toggleHabit(h.id) } label: {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 30))
                    .foregroundStyle(done ? Theme.green : Theme.sub.opacity(0.4))
            }
            .accessibilityLabel(done ? "取消打卡" : "打卡")
        }
        .padding(10)
        .background(done ? Theme.softColor(3) : Theme.cream)
        .clipShape(RoundedRectangle(cornerRadius: 16))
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
                    Header(title: "发现", sub: "看看大家的手账灵感", emoji: "✨")
                    ForEach(Store.posts) { p in postCard(p) }
                }
                .padding(18)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }
    func postCard(_ p: DiscoverPost) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack {
                Theme.softColor(p.colorIdx)
                VStack(spacing: 8) {
                    Text(p.emoji).font(.system(size: 56))
                    Text(p.title).font(cuteFont(20)).foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                    Text(p.tag).font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Theme.color(p.colorIdx)).clipShape(Capsule())
                }.padding(18)
            }
            .aspectRatio(1.15, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            Text(p.body).font(.system(size: 15)).foregroundStyle(Theme.ink.opacity(0.85)).lineSpacing(3)
            HStack(spacing: 20) {
                HStack(spacing: 8) {
                    Circle().fill(Theme.softColor(p.colorIdx + 1)).frame(width: 32, height: 32)
                        .overlay(Text(String(p.author.prefix(1))).font(cuteFont(13)).foregroundStyle(Theme.ink))
                    Text(p.author).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.ink)
                }
                Spacer()
                Button {
                    if store.liked.contains(p.id) { store.liked.remove(p.id) } else { store.liked.insert(p.id) }
                } label: {
                    Label("\(p.likes + (store.liked.contains(p.id) ? 1 : 0))",
                          systemImage: store.liked.contains(p.id) ? "heart.fill" : "heart")
                        .foregroundStyle(store.liked.contains(p.id) ? Theme.pink : Theme.sub)
                }
                Button {
                    if store.faved.contains(p.id) { store.faved.remove(p.id) } else { store.faved.insert(p.id) }
                } label: {
                    Image(systemName: store.faved.contains(p.id) ? "bookmark.fill" : "bookmark")
                        .foregroundStyle(store.faved.contains(p.id) ? Theme.yellow : Theme.sub)
                }
            }
            .font(.system(size: 14, weight: .semibold))
        }
        .padding(14).cardStyle()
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
                    Header(title: "我的", sub: "记录让生活发光", emoji: "🐱")
                    HStack(spacing: 14) {
                        Circle().fill(Theme.softColor(0)).frame(width: 68, height: 68)
                            .overlay(Text("🐰").font(.system(size: 36)))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(store.nickname).font(cuteFont(21)).foregroundStyle(Theme.ink)
                            Text("手账小达人 · 坚持记录中").font(.system(size: 12)).foregroundStyle(Theme.sub)
                        }
                        Spacer()
                        Button("改名") { nameText = store.nickname; editingName = true }
                            .font(cuteFont(13)).foregroundStyle(.white)
                            .padding(.horizontal, 14).frame(height: 34)
                            .background(Theme.pink).clipShape(Capsule())
                    }
                    .padding(16).cardStyle()
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        statCard("📔", "手账本", "\(store.journals.count) 本", 0)
                        statCard("💖", "心情记录", "\(store.moods.count) 天", 1)
                        statCard("🔥", "最长连续打卡", "\(bestStreak) 天", 2)
                        statCard("⭐", "收藏", "\(store.faved.count) 篇", 3)
                        statCard("❤️", "点赞", "\(store.liked.count) 篇", 4)
                        statCard("✅", "习惯", "\(store.habits.count) 个", 5)
                    }
                    VStack(spacing: 0) {
                        row("💾", "本地存储", "已保存在本机")
                        row("☁️", "云同步", "未开启")
                        row("👑", "会员", "敬请期待")
                        row("ℹ️", "关于贴贴手账", "v2.0 年轻版")
                    }
                    .padding(.vertical, 6).cardStyle()
                }
                .padding(18)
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
    func statCard(_ emoji: String, _ title: String, _ value: String, _ idx: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(emoji).font(.system(size: 28))
            Text(value).font(cuteFont(20)).foregroundStyle(Theme.ink)
            Text(title).font(.system(size: 12)).foregroundStyle(Theme.sub)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.softColor(idx))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
    func row(_ emoji: String, _ title: String, _ value: String) -> some View {
        HStack(spacing: 12) {
            Text(emoji).font(.system(size: 18))
            Text(title).font(.system(size: 15, weight: .medium)).foregroundStyle(Theme.ink)
            Spacer()
            Text(value).font(.system(size: 12)).foregroundStyle(Theme.sub)
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
    }
}
