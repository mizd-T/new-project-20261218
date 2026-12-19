import SwiftUI

@MainActor
final class Store: ObservableObject {
    @Published var journals: [Journal] = [] { didSet { save() } }
    @Published var liked: Set<Int> = [] { didSet { saveMeta() } }
    @Published var faved: Set<Int> = [] { didSet { saveMeta() } }
    @Published var nickname: String = "小记录家" { didSet { saveMeta() } }
    @Published var moods: [String: String] = [:] { didSet { saveMeta() } }
    @Published var habits: [Habit] = [] { didSet { saveMeta() } }
    @Published var themeIdx: Int = 0 { didSet { UserDefaults.standard.set(themeIdx, forKey: "themeIdx") } }
    @Published var darkMode: Bool = false { didSet { UserDefaults.standard.set(darkMode, forKey: "darkMode") } }
    @Published var tabBarHideCount: Int = 0
    @Published var homeListLayout: Bool = false { didSet { UserDefaults.standard.set(homeListLayout, forKey: "homeListLayout") } }
    private var loading = false
    private var saveWork: DispatchWorkItem?
    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("journals.json")
    }
    init() {
        loading = true
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([Journal].self, from: data) {
            journals = decoded.map(Self.sanitized) // 删光也尊重，不复活示例
        } else {
            journals = [Self.sample()]
        }
        let d = UserDefaults.standard
        themeIdx = d.integer(forKey: "themeIdx")
        darkMode = d.bool(forKey: "darkMode")
        homeListLayout = d.bool(forKey: "homeListLayout")
        liked = Set(d.array(forKey: "liked") as? [Int] ?? [])
        faved = Set(d.array(forKey: "faved") as? [Int] ?? [])
        nickname = d.string(forKey: "nickname") ?? "小记录家"
        moods = d.dictionary(forKey: "moods") as? [String: String] ?? [:]
        if let data = d.data(forKey: "habits"),
           let decoded = try? JSONDecoder().decode([Habit].self, from: data) {
            habits = decoded
        } else {
            habits = [Habit(name: "喝水", emoji: "drop.fill"), Habit(name: "运动", emoji: "figure.run"), Habit(name: "读书", emoji: "book.fill")]
        }
        loading = false
    }
    private func save() {
        guard !loading else { return }
        // 防抖：拖拽落盘等连续修改合并成一次写盘，不在手势里同步编码整本（含照片）
        saveWork?.cancel()
        let snapshot = journals
        let url = fileURL
        let work = DispatchWorkItem {
            if let data = try? JSONEncoder().encode(snapshot) { try? data.write(to: url, options: .atomic) }
        }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: work)
    }
    private func saveMeta() {
        guard !loading else { return }
        let d = UserDefaults.standard
        d.set(Array(liked), forKey: "liked"); d.set(Array(faved), forKey: "faved")
        d.set(nickname, forKey: "nickname"); d.set(moods, forKey: "moods")
        if let data = try? JSONEncoder().encode(habits) { d.set(data, forKey: "habits") }
    }
    func flushSave() { // 切后台立刻落盘，防抖窗口内被杀丢数据
        saveWork?.cancel()
        if let data = try? JSONEncoder().encode(journals) { try? data.write(to: fileURL, options: .atomic) }
    }
    func binding(for id: UUID) -> Binding<Journal> {
        Binding(get: { self.journals.first(where: { $0.id == id }) ?? Journal(title: "手账") },
                set: { new in
                    if let i = self.journals.firstIndex(where: { $0.id == id }) {
                        var j = new; j.updated = Date(); self.journals[i] = j
                    }
                })
    }
    func add(_ j: Journal) { journals.insert(j, at: 0) }
    func delete(_ id: UUID) { journals.removeAll { $0.id == id } }
    func rename(_ id: UUID, _ name: String) {
        if let i = journals.firstIndex(where: { $0.id == id }) { journals[i].title = name }
    }
    func setMood(_ emoji: String, for date: Date = Date()) { moods[dayKey(date)] = emoji }
    func toggleHabit(_ id: UUID) {
        guard let i = habits.firstIndex(where: { $0.id == id }) else { return }
        let key = dayKey(Date())
        if habits[i].doneDates.contains(key) {
            habits[i].doneDates.removeAll { $0 == key }
        } else {
            habits[i].doneDates.append(key)
        }
    }
    // 旧数据里文字带的 emoji 清掉，只留文字本身
    static func sanitized(_ j: Journal) -> Journal {
        var j = j
        j.title = stripEmoji(j.title)
        for pi in j.pages.indices {
            for ei in j.pages[pi].elements.indices where [.text, .note, .stamp].contains(j.pages[pi].elements[ei].kind) {
                j.pages[pi].elements[ei].text = stripEmoji(j.pages[pi].elements[ei].text)
            }
        }
        return j
    }
    static func stripEmoji(_ text: String) -> String {
        let kept = text.unicodeScalars.filter { sc in
            !(sc.properties.isEmojiPresentation
              || (0x1F000...0x1FAFF).contains(sc.value)
              || (0x2600...0x27BF).contains(sc.value)
              || sc.value == 0xFE0F || sc.value == 0x200D)
        }
        return String(String.UnicodeScalarView(kept))
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    static func sample() -> Journal {
        var j = Journal(title: "我的快乐手账")
        j.coverEmoji = "flower"; j.coverIdx = 0; j.coverPattern = 2; j.coverTitleStyle = 0
        var p1 = JournalPage(); p1.paper = .pink
        p1.elements = [
            JournalElement(kind: .sticker, text: "rainbow", x: 0.82, y: 0.10, z: 1, fontSize: 52, colorIdx: 0),
            JournalElement(kind: .text, text: "今天超开心", x: 0.5, y: 0.20, z: 2, fontSize: 32, colorIdx: 0, fontStyle: 0),
            JournalElement(kind: .text, text: "吃了小蛋糕\n拍了好多照片\n和朋友贴贴", x: 0.5, y: 0.45, z: 3, fontSize: 19, colorIdx: 11, fontStyle: 0),
            JournalElement(kind: .sticker, text: "star", x: 0.16, y: 0.68, rotation: -12, z: 4, fontSize: 42, colorIdx: 3),
            JournalElement(kind: .note, text: "明天也要元气满满", x: 0.55, y: 0.82, rotation: -2, z: 5, fontSize: 16, colorIdx: 0)
        ]
        var p2 = JournalPage(); p2.paper = .lined
        p2.elements = [
            JournalElement(kind: .text, text: "第二页", x: 0.5, y: 0.16, z: 1, fontSize: 28, colorIdx: 5, fontStyle: 0),
            JournalElement(kind: .text, text: "一本手账有很多页\n左右滑动就能翻页\n点编辑继续往下写", x: 0.5, y: 0.42, z: 2, fontSize: 19, colorIdx: 11, fontStyle: 0),
            JournalElement(kind: .sticker, text: "cloud", x: 0.78, y: 0.72, z: 3, fontSize: 54, colorIdx: 5)
        ]
        var p3 = JournalPage(); p3.paper = .dots
        p3.elements = [
            JournalElement(kind: .text, text: "愿望清单", x: 0.5, y: 0.18, z: 1, fontSize: 28, colorIdx: 6, fontStyle: 0),
            JournalElement(kind: .note, text: "去海边看日落", x: 0.5, y: 0.42, rotation: 2, z: 2, fontSize: 17, colorIdx: 4),
            JournalElement(kind: .sticker, text: "sun", x: 0.2, y: 0.72, z: 3, fontSize: 50, colorIdx: 3)
        ]
        j.pages = [p1, p2, p3]
        return j
    }
    static let templates: [TemplateItem] = [
        .init(name: "每日心情", category: "日常记录", desc: "心情加三件小事", users: "32.4k", free: true, paper: .pink, lines: ["今天的心情", "开心的事", "好吃的", "想夸夸自己"], emoji: "heart", colorIdx: 0),
        .init(name: "周计划", category: "周计划", desc: "一周安排一目了然", users: "21.1k", free: true, paper: .sky, lines: ["本周计划", "周一到周三", "周四到周五", "周末安排"], emoji: "calendar", colorIdx: 4),
        .init(name: "旅行日记", category: "旅行手账", desc: "照片车票全贴上", users: "28.2k", free: false, paper: .lemon, lines: ["出发啦", "到了哪里", "最好看的风景", "最好吃的"], emoji: "airplane", colorIdx: 2),
        .init(name: "追剧笔记", category: "读书笔记", desc: "名场面和台词", users: "17.6k", free: true, paper: .lilac, lines: ["追剧中", "剧名", "名场面", "最爱台词"], emoji: "play.rectangle.fill", colorIdx: 5),
        .init(name: "探店打卡", category: "美食打卡", desc: "好吃的都记下", users: "25.3k", free: true, paper: .dots, lines: ["探店啦", "店名", "必点", "评分"], emoji: "cup.and.saucer.fill", colorIdx: 1),
        .init(name: "情绪树洞", category: "情绪日记", desc: "把不开心写出来", users: "19.0k", free: false, paper: .mint, lines: ["树洞时间", "发生了什么", "我的感受", "抱抱自己"], emoji: "leaf", colorIdx: 3),
        .init(name: "生日派对", category: "节日主题", desc: "愿望和礼物清单", users: "14.8k", free: true, paper: .hearts, lines: ["生日快乐", "愿望清单", "收到的礼物", "和谁一起"], emoji: "balloon", colorIdx: 0),
        .init(name: "学习打卡", category: "日常记录", desc: "每天进步一点点", users: "16.9k", free: true, paper: .grid, lines: ["学习打卡", "今天学了", "难点", "奖励自己"], emoji: "book.fill", colorIdx: 4),
        .init(name: "健身记录", category: "日常记录", desc: "汗水和成就感", users: "12.5k", free: true, paper: .mint, lines: ["动起来", "项目", "时长", "身体感觉"], emoji: "figure.run", colorIdx: 3),
        .init(name: "购物清单", category: "周计划", desc: "想买的都在这", users: "11.2k", free: true, paper: .stars, lines: ["购物清单", "必需品", "心愿单", "预算"], emoji: "bag.fill", colorIdx: 2)
    ]
    static let posts: [DiscoverPost] = [
        .init(id: 1, title: "樱花季手账大公开", author: "桃子汽水", body: "粉色系拼贴太治愈了，贴纸加照片加花字，一页搞定春天。", tag: "日常记录", likes: 1284, emoji: "flower", colorIdx: 0),
        .init(id: 2, title: "成都三天吃喝手账", author: "干饭小分队", body: "火锅串串冰粉全贴上了，探店模板真的好用，评分都标好了。", tag: "美食打卡", likes: 2561, emoji: "cup.and.saucer.fill", colorIdx: 1),
        .init(id: 3, title: "坚持打卡30天啦", author: "早起的鸟", body: "习惯打卡连续30天，成就感爆棚，心情日历也满满当当。", tag: "日常记录", likes: 973, emoji: "trophy.fill", colorIdx: 2),
        .init(id: 4, title: "海边旅行拼贴页", author: "浪花朵朵", body: "照片拼贴加贝壳贴纸加蓝色背景纸，夏天一下子就回来了。", tag: "旅行手账", likes: 1840, emoji: "sun", colorIdx: 4),
        .init(id: 5, title: "我的追剧手账本", author: "剧迷小圆", body: "每一集都记名场面，追完一整本都是回忆，太有仪式感了。", tag: "读书笔记", likes: 761, emoji: "play.rectangle.fill", colorIdx: 5),
        .init(id: 6, title: "生日派对记录页", author: "蛋糕侠", body: "愿望清单实现了两个，把礼物照片都贴上去了，幸福感拉满。", tag: "节日主题", likes: 1102, emoji: "balloon", colorIdx: 0)
    ]
    func applyTemplate(_ t: TemplateItem) -> Journal {
        var j = Journal(title: t.name)
        j.coverEmoji = t.emoji; j.coverIdx = t.colorIdx; j.coverPattern = 1; j.coverTitleStyle = 0
        var els: [JournalElement] = [
            JournalElement(kind: .sticker, text: t.emoji, x: 0.84, y: 0.09, rotation: 8, z: 1, fontSize: 46, colorIdx: t.colorIdx),
            JournalElement(kind: .sticker, text: "sparkle", x: 0.14, y: 0.14, z: 1, fontSize: 32, colorIdx: 2)
        ]
        for (i, line) in t.lines.enumerated() {
            els.append(JournalElement(kind: .text, text: line, x: 0.5, y: 0.24 + Double(i) * 0.16,
                                      z: i + 2, fontSize: i == 0 ? 30 : 19,
                                      colorIdx: i == 0 ? t.colorIdx : 11, fontStyle: 0))
        }
        var pg = JournalPage(); pg.paper = t.paper; pg.elements = els
        var blank = JournalPage(); blank.paper = t.paper
        j.pages = [pg, blank]
        add(j)
        return j
    }
}
