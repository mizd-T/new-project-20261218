import SwiftUI

@MainActor
final class Store: ObservableObject {
    @Published var journals: [Journal] = [] { didSet { save() } }
    @Published var liked: Set<Int> = [] { didSet { saveMeta() } }
    @Published var faved: Set<Int> = [] { didSet { saveMeta() } }
    @Published var nickname: String = "记录者" { didSet { saveMeta() } }
    private var loading = false
    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("journals.json")
    }
    init() {
        loading = true
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([Journal].self, from: data), !decoded.isEmpty {
            journals = decoded
        } else {
            journals = [Self.sample()]
        }
        let d = UserDefaults.standard
        liked = Set(d.array(forKey: "liked") as? [Int] ?? [])
        faved = Set(d.array(forKey: "faved") as? [Int] ?? [])
        nickname = d.string(forKey: "nickname") ?? "记录者"
        loading = false
    }
    private func save() {
        guard !loading else { return }
        if let data = try? JSONEncoder().encode(journals) { try? data.write(to: fileURL, options: .atomic) }
    }
    private func saveMeta() {
        guard !loading else { return }
        let d = UserDefaults.standard
        d.set(Array(liked), forKey: "liked"); d.set(Array(faved), forKey: "faved"); d.set(nickname, forKey: "nickname")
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
    static func sample() -> Journal {
        var j = Journal(title: "冬日散步")
        j.paper = .lined
        j.elements = [
            JournalElement(kind: .tape, x: 0.5, y: 0.10, rotation: -3, z: 1),
            JournalElement(kind: .text, text: "冬日散步", x: 0.5, y: 0.22, z: 2, fontSize: 30),
            JournalElement(kind: .text, text: "风把旧书页吹得很轻。\n今天只记三件小事，\n其余的，留给明天。", x: 0.5, y: 0.45, z: 3, fontSize: 17),
            JournalElement(kind: .stamp, text: "已阅", x: 0.78, y: 0.72, rotation: -8, z: 4),
            JournalElement(kind: .note, text: "茶 · 书 · 慢一点", x: 0.35, y: 0.82, rotation: 2, z: 5, fontSize: 15)
        ]
        return j
    }
    static let templates: [TemplateItem] = [
        .init(name: "一日三记", category: "日常记录", desc: "晨间一念 · 午后小事 · 夜里回望", users: "12.4k", free: true, paper: .lined, lines: ["一日三记", "晨间一念：", "午后小事：", "夜里回望："]),
        .init(name: "周计划页", category: "周计划", desc: "一周七格，留白比计划多", users: "9.1k", free: true, paper: .grid, lines: ["本周", "一  二  三  四", "五  六  日", "只做最重要的三件"]),
        .init(name: "旅行手账", category: "旅行手账", desc: "车票、街道与一顿饭", users: "18.2k", free: false, paper: .kraft, lines: ["在路上", "抵达：", "看见：", "吃到：", "想带回家的："]),
        .init(name: "读书笔记", category: "读书笔记", desc: "摘句与批注，像旧书边注", users: "7.6k", free: true, paper: .plain, lines: ["读书笔记", "书名：", "摘一句：", "我的批注："]),
        .init(name: "美食打卡", category: "美食打卡", desc: "一餐一页，不喧闹", users: "5.3k", free: true, paper: .lined, lines: ["今日一餐", "店名：", "味道：", "下次还来吗："]),
        .init(name: "情绪日记", category: "情绪日记", desc: "给情绪一个安静的位置", users: "11.0k", free: false, paper: .plain, lines: ["今天的心情", "发生了什么：", "身体感觉：", "想对自己说："]),
        .init(name: "节日主题", category: "节日主题", desc: "节气与纪念日索引页", users: "4.8k", free: true, paper: .kraft, lines: ["这一天", "日期：", "和谁一起：", "留一句："]),
        .init(name: "晨间页", category: "日常记录", desc: "醒来先写三行", users: "6.9k", free: true, paper: .grid, lines: ["晨间页", "梦：", "今天想慢一点的是："])
    ]
    static let posts: [DiscoverPost] = [
        .init(id: 1, title: "在旧书店待了一下午", author: "青禾", body: "只买了一本旧诗集，纸页有阳光的味道。把收据贴在这一页，像一张小小的书签。", tag: "日常记录", likes: 128),
        .init(id: 2, title: "京都的雨与车站", author: "远山", body: "雨下得很克制。车站的木椅、热茶、和一页没写完的计划。", tag: "旅行手账", likes: 256),
        .init(id: 3, title: "读完《山月记》", author: "阿棠", body: "摘了三句，批注比原文还长。旧书的边注原来就是最早的手账。", tag: "读书笔记", likes: 97),
        .init(id: 4, title: "一周只做三件事", author: "林晚", body: "把周计划删到只剩三件，反而都做完了。留白不是偷懒。", tag: "周计划", likes: 184),
        .init(id: 5, title: "巷口的面馆", author: "小满", body: "汤头清，葱花少。老板记得我不要香菜，这就够记一页了。", tag: "美食打卡", likes: 76)
    ]
    func applyTemplate(_ t: TemplateItem) -> Journal {
        var j = Journal(title: t.name)
        j.paper = t.paper
        var els: [JournalElement] = [JournalElement(kind: .tape, x: 0.5, y: 0.08, rotation: -2, z: 1)]
        for (i, line) in t.lines.enumerated() {
            els.append(JournalElement(kind: .text, text: line, x: 0.5, y: 0.20 + Double(i) * 0.15, z: i + 2, fontSize: i == 0 ? 28 : 17))
        }
        els.append(JournalElement(kind: .stamp, text: "存档", x: 0.80, y: 0.88, rotation: -6, z: 99))
        j.elements = els
        add(j)
        return j
    }
}
