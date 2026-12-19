import SwiftUI

@main
struct VintageJournalApp: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup { ContentView().environmentObject(store).tint(Theme.ink) }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView().tabItem { Label("首页", systemImage: "book.closed") }
            TemplatesView().tabItem { Label("模板", systemImage: "rectangle.grid.2x2") }
            DiscoverView().tabItem { Label("发现", systemImage: "newspaper") }
            ProfileView().tabItem { Label("我的", systemImage: "person.crop.circle") }
        }
    }
}

struct Header: View {
    let title: String; let sub: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(sub).font(.system(size: 11)).tracking(2).foregroundStyle(Theme.sage)
            Text(title).font(serifFont(28, weight: .semibold)).foregroundStyle(Theme.ink)
            Rectangle().fill(Theme.line).frame(height: 1).padding(.top, 8)
        }
    }
}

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
                VStack(alignment: .leading, spacing: 24) {
                    Header(title: "旧书手账", sub: dateText + " · 安静记录")
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                        ForEach(store.journals) { j in
                            NavigationLink { EditorView(journal: store.binding(for: j.id)) } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    ZStack {
                                        PaperBackground(paper: j.paper)
                                        VStack(spacing: 6) {
                                            Text(j.title).font(serifFont(16, weight: .semibold)).foregroundStyle(Theme.ink).lineLimit(2)
                                            Text("— \(j.page) —").font(serifFont(11)).foregroundStyle(Theme.ink.opacity(0.5))
                                        }.padding(12)
                                    }
                                    .aspectRatio(0.75, contentMode: .fit)
                                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.line, lineWidth: 1))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                                    Text(j.title).font(serifFont(15)).foregroundStyle(Theme.ink).lineLimit(1)
                                    Text(j.updated.formatted(date: .abbreviated, time: .shortened))
                                        .font(.system(size: 11)).foregroundStyle(Theme.ink.opacity(0.55))
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("手账本 \(j.title)")
                            .contextMenu {
                                Button { renaming = j; renameText = j.title } label: { Label("重命名", systemImage: "pencil") }
                                Button(role: .destructive) { store.delete(j.id) } label: { Label("删除", systemImage: "trash") }
                            }
                        }
                    }
                    Button { newName = ""; showNew = true } label: {
                        Label("新建手账本", systemImage: "plus")
                            .font(.system(size: 15)).frame(maxWidth: .infinity).frame(height: 44)
                            .foregroundStyle(Theme.paper).background(Theme.ink)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    .accessibilityLabel("新建手账本")
                }
                .padding(16)
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationBarHidden(true)
            .alert("新建手账本", isPresented: $showNew) {
                TextField("本子名", text: $newName)
                Button("取消", role: .cancel) {}
                Button("创建") { store.add(Journal(title: newName.isEmpty ? "未命名手账" : newName)) }
            }
            .alert("重命名", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("本子名", text: $renameText)
                Button("取消", role: .cancel) { renaming = nil }
                Button("保存") { if let r = renaming { store.rename(r.id, renameText) }; renaming = nil }
            }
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
                    Header(title: "模板中心", sub: "书页目录 · 一键套用")
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").foregroundStyle(Theme.sage)
                        TextField("搜索模板", text: $query).font(.system(size: 15))
                    }
                    .padding(12).cardStyle()
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(cats, id: \.self) { c in
                                Button(c) { category = c }
                                    .font(.system(size: 12)).padding(.horizontal, 12).frame(height: 32)
                                    .foregroundStyle(category == c ? Theme.paper : Theme.ink)
                                    .background(category == c ? Theme.ink : Color.clear)
                                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(Theme.line, lineWidth: 1))
                                    .clipShape(RoundedRectangle(cornerRadius: 2))
                            }
                        }
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                        ForEach(filtered) { t in
                            VStack(alignment: .leading, spacing: 8) {
                                ZStack {
                                    PaperBackground(paper: t.paper)
                                    VStack(spacing: 6) {
                                        Text(t.lines.first ?? t.name).font(serifFont(16, weight: .semibold)).foregroundStyle(Theme.ink)
                                        Rectangle().fill(Theme.sage.opacity(0.6)).frame(width: 28, height: 1)
                                        Text(t.desc).font(.system(size: 11)).foregroundStyle(Theme.ink.opacity(0.65))
                                            .multilineTextAlignment(.center)
                                    }.padding(12)
                                }
                                .aspectRatio(0.75, contentMode: .fit)
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.line, lineWidth: 1))
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                                HStack {
                                    Text(t.name).font(serifFont(15)).foregroundStyle(Theme.ink)
                                    Spacer()
                                    Text(t.free ? "免费" : "会员").font(.system(size: 11)).foregroundStyle(Theme.sage)
                                        .padding(.horizontal, 6).padding(.vertical, 2)
                                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(Theme.sage.opacity(0.6), lineWidth: 1))
                                }
                                Text("\(t.category) · \(t.users) 人使用").font(.system(size: 11)).foregroundStyle(Theme.ink.opacity(0.55))
                                Button("套用") { applied = store.applyTemplate(t) }
                                    .font(.system(size: 13)).frame(maxWidth: .infinity).frame(height: 44)
                                    .foregroundStyle(Theme.ink)
                                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.ink.opacity(0.4), lineWidth: 1))
                            }
                            .padding(12).cardStyle()
                        }
                    }
                    if filtered.isEmpty { Text("没有找到这样的模板。").font(serifFont(15)).foregroundStyle(Theme.ink.opacity(0.6)) }
                }
                .padding(16)
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationBarHidden(true)
            .navigationDestination(item: $applied) { j in EditorView(journal: store.binding(for: j.id)) }
        }
    }
}

struct DiscoverView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Header(title: "发现", sub: "杂志排版 · 慢慢看")
                    ForEach(Store.posts) { p in
                        VStack(alignment: .leading, spacing: 12) {
                            ZStack {
                                PaperBackground(paper: p.id % 2 == 0 ? .kraft : .lined)
                                VStack(spacing: 8) {
                                    Text(p.tag).font(.system(size: 11)).tracking(2).foregroundStyle(Theme.sage)
                                    Text(p.title).font(serifFont(20, weight: .semibold)).foregroundStyle(Theme.ink)
                                        .multilineTextAlignment(.center)
                                }.padding(16)
                            }
                            .aspectRatio(0.8, contentMode: .fit)
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.line, lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                            Text(p.body).font(.system(size: 15)).foregroundStyle(Theme.ink.opacity(0.85)).lineSpacing(4)
                            HStack(spacing: 24) {
                                Text(p.author).font(serifFont(12)).foregroundStyle(Theme.ink.opacity(0.6))
                                Spacer()
                                Button {
                                    if store.liked.contains(p.id) { store.liked.remove(p.id) } else { store.liked.insert(p.id) }
                                } label: {
                                    Label("\(p.likes + (store.liked.contains(p.id) ? 1 : 0))",
                                          systemImage: store.liked.contains(p.id) ? "heart.fill" : "heart")
                                }
                                .accessibilityLabel("点赞")
                                Button {
                                    if store.faved.contains(p.id) { store.faved.remove(p.id) } else { store.faved.insert(p.id) }
                                } label: { Image(systemName: store.faved.contains(p.id) ? "bookmark.fill" : "bookmark") }
                                .accessibilityLabel("收藏")
                            }
                            .font(.system(size: 13)).foregroundStyle(Theme.ink)
                            Rectangle().fill(Theme.line).frame(height: 1)
                        }
                    }
                }
                .padding(16)
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }
}

struct ProfileView: View {
    @EnvironmentObject var store: Store
    @State private var editingName = false
    @State private var nameText = ""
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Header(title: "我的", sub: "版权页 · 目录")
                    HStack(spacing: 16) {
                        Circle().fill(Theme.kraft.opacity(0.6)).frame(width: 56, height: 56)
                            .overlay(Text(String(store.nickname.prefix(1))).font(serifFont(20)).foregroundStyle(Theme.ink))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(store.nickname).font(serifFont(20, weight: .semibold)).foregroundStyle(Theme.ink)
                            Text("像一本随身携带的旧书").font(.system(size: 12)).foregroundStyle(Theme.ink.opacity(0.6))
                        }
                        Spacer()
                        Button("改名") { nameText = store.nickname; editingName = true }
                            .font(.system(size: 13)).foregroundStyle(Theme.sage)
                    }
                    VStack(spacing: 0) {
                        row("01", "我的手账本", "\(store.journals.count) 本")
                        row("02", "收藏", "\(store.faved.count) 篇")
                        row("03", "点赞", "\(store.liked.count) 篇")
                        row("04", "本地存储", "已保存在本机")
                        row("05", "云同步", "未开启")
                        row("06", "会员", "克制版 · 暂未开放")
                    }
                    .cardStyle()
                    Text("复古只做材质与排版，极简负责留白与层级。")
                        .font(serifFont(12)).foregroundStyle(Theme.ink.opacity(0.55))
                }
                .padding(16)
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationBarHidden(true)
            .alert("昵称", isPresented: $editingName) {
                TextField("昵称", text: $nameText)
                Button("取消", role: .cancel) {}
                Button("保存") { if !nameText.isEmpty { store.nickname = nameText } }
            }
        }
    }
    func row(_ no: String, _ title: String, _ value: String) -> some View {
        HStack(spacing: 16) {
            Text(no).font(serifFont(11)).foregroundStyle(Theme.sage)
            Text(title).font(.system(size: 15)).foregroundStyle(Theme.ink)
            Spacer()
            Text(value).font(.system(size: 12)).foregroundStyle(Theme.ink.opacity(0.6))
        }
        .padding(16)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1).padding(.leading, 16) }
    }
}
