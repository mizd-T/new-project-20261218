import SwiftUI

enum PaperKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case lined = "横线纸", grid = "格子纸", kraft = "牛皮纸", plain = "奶油纸"
    case pink = "樱花粉", sky = "天空蓝", lemon = "柠檬黄", mint = "薄荷绿"
    case dots = "波点纸", stars = "星星纸", hearts = "爱心纸", lilac = "香芋紫"
    case peach = "蜜桃橘", wave = "波浪纸", confetti = "彩屑纸", check = "棋盘纸"
    var id: String { rawValue }
    var base: Color {
        switch self {
        case .kraft: return Color(red: 0.94, green: 0.88, blue: 0.78)
        case .pink, .hearts: return Color(red: 0.99, green: 0.94, blue: 0.93)
        case .sky: return Color(red: 0.93, green: 0.96, blue: 0.98)
        case .lemon, .stars: return Color(red: 0.99, green: 0.97, blue: 0.90)
        case .mint: return Color(red: 0.93, green: 0.97, blue: 0.94)
        case .lilac: return Color(red: 0.96, green: 0.94, blue: 0.98)
        case .peach, .wave, .confetti: return Color(red: 0.99, green: 0.95, blue: 0.91)
        case .check: return Color(red: 0.97, green: 0.96, blue: 0.93)
        case .dots: return Color(red: 0.99, green: 0.95, blue: 0.92)
        default: return Color(red: 0.99, green: 0.97, blue: 0.94)
        }
    }
    var accent: Color {
        switch self {
        case .sky: return Theme.dustyBlue
        case .lemon, .stars: return Theme.mustard
        case .mint: return Theme.sage
        case .lilac: return Theme.lavender
        default: return Theme.primary
        }
    }
}

enum ElementKind: String, Codable, Hashable { case text, image, tape, note, stamp, sketch, sticker }

struct JournalElement: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var kind: ElementKind
    var text: String = ""
    var x: Double = 0.5
    var y: Double = 0.5
    var scale: Double = 1
    var rotation: Double = 0
    var z: Int = 0
    var fontSize: Double = 20
    var serif: Bool = false
    var imageData: Data? = nil
    var colorIdx: Int? = nil
    var fontStyle: Int? = nil
}

struct Stroke: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var points: [CGPoint] = []
    var width: Double = 3
    var eraser: Bool = false
    var colorIdx: Int? = nil
    var highlighter: Bool? = nil
}

struct JournalPage: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var paper: PaperKind = .plain
    var elements: [JournalElement] = []
    var strokes: [Stroke] = []
}

struct Journal: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var title: String
    var created = Date()
    var updated = Date()
    var pages: [JournalPage] = [JournalPage()]
    var coverEmoji: String? = nil
    var coverIdx: Int? = nil
    var coverPattern: Int? = nil
    var coverTitleStyle: Int? = nil

    init(id: UUID = UUID(), title: String, created: Date = Date(), updated: Date = Date(),
         pages: [JournalPage] = [JournalPage()], coverEmoji: String? = nil, coverIdx: Int? = nil,
         coverPattern: Int? = nil, coverTitleStyle: Int? = nil) {
        self.id = id; self.title = title; self.created = created; self.updated = updated
        self.pages = pages.isEmpty ? [JournalPage()] : pages
        self.coverEmoji = coverEmoji; self.coverIdx = coverIdx
        self.coverPattern = coverPattern; self.coverTitleStyle = coverTitleStyle
    }
    enum CodingKeys: String, CodingKey {
        case id, title, created, updated, pages, coverEmoji, coverIdx, coverPattern, coverTitleStyle
        case paper, elements, strokes, page
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? "手账"
        created = try c.decodeIfPresent(Date.self, forKey: .created) ?? Date()
        updated = try c.decodeIfPresent(Date.self, forKey: .updated) ?? Date()
        coverEmoji = try c.decodeIfPresent(String.self, forKey: .coverEmoji)
        coverIdx = try c.decodeIfPresent(Int.self, forKey: .coverIdx)
        coverPattern = try c.decodeIfPresent(Int.self, forKey: .coverPattern)
        coverTitleStyle = try c.decodeIfPresent(Int.self, forKey: .coverTitleStyle)
        if let ps = try c.decodeIfPresent([JournalPage].self, forKey: .pages), !ps.isEmpty {
            pages = ps
        } else {
            // 旧版单页数据迁移：一本一页 -> 一本多页的第一页
            var pg = JournalPage()
            pg.paper = try c.decodeIfPresent(PaperKind.self, forKey: .paper) ?? .plain
            pg.elements = try c.decodeIfPresent([JournalElement].self, forKey: .elements) ?? []
            pg.strokes = try c.decodeIfPresent([Stroke].self, forKey: .strokes) ?? []
            pages = [pg]
        }
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id); try c.encode(title, forKey: .title)
        try c.encode(created, forKey: .created); try c.encode(updated, forKey: .updated)
        try c.encode(pages, forKey: .pages)
        try c.encodeIfPresent(coverEmoji, forKey: .coverEmoji)
        try c.encodeIfPresent(coverIdx, forKey: .coverIdx)
        try c.encodeIfPresent(coverPattern, forKey: .coverPattern)
        try c.encodeIfPresent(coverTitleStyle, forKey: .coverTitleStyle)
    }
}

struct Habit: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var emoji: String = "star.fill"
    var doneDates: [String] = []
    func streak(today: Date = Date()) -> Int {
        let set = Set(doneDates)
        var count = 0
        var day = today
        if !set.contains(dayKey(day)) {
            day = Calendar.current.date(byAdding: .day, value: -1, to: day) ?? day
        }
        while set.contains(dayKey(day)) {
            count += 1
            day = Calendar.current.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return count
    }
}

func dayKey(_ date: Date) -> String {
    let f = DateFormatter()
    f.dateFormat = "yyyy-MM-dd"
    return f.string(from: date)
}

struct TemplateItem: Identifiable {
    let id = UUID(); let name: String; let category: String; let desc: String
    let users: String; let free: Bool; let paper: PaperKind; let lines: [String]
    let emoji: String; let colorIdx: Int
}

struct DiscoverPost: Identifiable {
    let id: Int; let title: String; let author: String; let body: String
    let tag: String; let likes: Int; let emoji: String; let colorIdx: Int
}

enum Theme {
    static var dark: Bool { UserDefaults.standard.bool(forKey: "darkMode") }
    static let themeColors: [Color] = [
        Color(red: 0.87, green: 0.38, blue: 0.46), Color(red: 0.42, green: 0.58, blue: 0.72),
        Color(red: 0.45, green: 0.62, blue: 0.52), Color(red: 0.58, green: 0.52, blue: 0.72),
        Color(red: 0.80, green: 0.48, blue: 0.36), Color(red: 0.36, green: 0.62, blue: 0.62),
        Color(red: 0.82, green: 0.64, blue: 0.32), Color(red: 0.30, green: 0.32, blue: 0.38)
    ]
    static let themeNames = ["莓果粉", "雾霾蓝", "鼠尾草", "香芋紫", "陶土橘", "湖水青", "芥末黄", "石墨灰"]
    static var themeIdx: Int { UserDefaults.standard.integer(forKey: "themeIdx") }
    static var primary: Color { themeColors[abs(themeIdx) % themeColors.count] }
    static var primarySoft: Color { primary.opacity(dark ? 0.28 : 0.14) }
    static var cream: Color { dark ? Color(red: 0.13, green: 0.12, blue: 0.14) : Color(red: 0.98, green: 0.965, blue: 0.94) }
    static var card: Color { dark ? Color(red: 0.19, green: 0.18, blue: 0.21) : Color.white }
    static var ink: Color { dark ? Color(red: 0.93, green: 0.91, blue: 0.89) : Color(red: 0.18, green: 0.16, blue: 0.20) }
    static var sub: Color { dark ? Color(red: 0.68, green: 0.66, blue: 0.70) : Color(red: 0.48, green: 0.46, blue: 0.50) }
    static var line: Color { dark ? Color(red: 0.32, green: 0.31, blue: 0.35) : Color(red: 0.90, green: 0.87, blue: 0.84) }
    static let pink = Color(red: 0.87, green: 0.38, blue: 0.46)
    static let sage = Color(red: 0.45, green: 0.62, blue: 0.52)
    static let dustyBlue = Color(red: 0.42, green: 0.58, blue: 0.72)
    static let mustard = Color(red: 0.82, green: 0.64, blue: 0.32)
    static let lavender = Color(red: 0.58, green: 0.52, blue: 0.72)
    static let terracotta = Color(red: 0.80, green: 0.48, blue: 0.36)
    static let teal = Color(red: 0.36, green: 0.62, blue: 0.62)
    static let yellow = mustard
    static let blue = dustyBlue
    static let green = sage
    static let purple = lavender
    static let orange = terracotta
    static var palette: [Color] {
        [primary, pink, terracotta, mustard, sage, dustyBlue, lavender, teal,
         Color(red: 0.92, green: 0.55, blue: 0.62), Color(red: 0.38, green: 0.44, blue: 0.78),
         Color(red: 0.55, green: 0.48, blue: 0.52), Color(red: 0.18, green: 0.16, blue: 0.20)]
    }
    static let soft: [Color] = [
        Color(red: 0.99, green: 0.93, blue: 0.92), Color(red: 0.97, green: 0.94, blue: 0.90),
        Color(red: 0.98, green: 0.96, blue: 0.89), Color(red: 0.93, green: 0.96, blue: 0.93),
        Color(red: 0.92, green: 0.95, blue: 0.98), Color(red: 0.95, green: 0.93, blue: 0.97),
        Color(red: 0.99, green: 0.95, blue: 0.91), Color(red: 0.93, green: 0.97, blue: 0.96)
    ]
    static func color(_ idx: Int?) -> Color { palette[abs(idx ?? 0) % palette.count] }
    // 封面浅色与 palette 同色系一一对应，避免封面底色和贴纸色对不上
    static let coverSoft: [Color] = [
        Color(red: 0.99, green: 0.92, blue: 0.92), Color(red: 0.99, green: 0.92, blue: 0.92),
        Color(red: 0.98, green: 0.93, blue: 0.89), Color(red: 0.98, green: 0.95, blue: 0.88),
        Color(red: 0.92, green: 0.96, blue: 0.93), Color(red: 0.92, green: 0.95, blue: 0.98),
        Color(red: 0.95, green: 0.93, blue: 0.98), Color(red: 0.92, green: 0.96, blue: 0.96),
        Color(red: 0.99, green: 0.93, blue: 0.94), Color(red: 0.93, green: 0.94, blue: 0.99),
        Color(red: 0.96, green: 0.94, blue: 0.95), Color(red: 0.93, green: 0.92, blue: 0.94)
    ]
    static func softColor(_ idx: Int) -> Color { coverSoft[abs(idx) % coverSoft.count] }
    static var primaryGradient: LinearGradient {
        LinearGradient(colors: [primary, primary.opacity(0.78)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// 设计规范：间距 4/8/12/16/20/24，页面边距 18，卡片圆角 20，内嵌圆角 14
enum Space {
    static let page: CGFloat = 18
    static let section: CGFloat = 20
    static let card: CGFloat = 16
    static let gap: CGFloat = 12
}
enum Radius {
    static let card: CGFloat = 20
    static let inner: CGFloat = 14
    static let button: CGFloat = 16
}

// 主按钮统一样式：高 50、圆角 16、主色底白字
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .frame(maxWidth: .infinity).frame(height: 50)
            .foregroundStyle(.white).background(Theme.primaryGradient)
            .shadow(color: Theme.primary.opacity(0.35), radius: 10, y: 4)
            .clipShape(RoundedRectangle(cornerRadius: Radius.button))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// 空状态统一样式：图标圆底 + 一句话 + 可选按钮
struct EmptyState: View {
    let icon: String
    let title: String
    var hint: String = ""
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 24, weight: .semibold))
                .foregroundStyle(Theme.primary)
                .frame(width: 60, height: 60).background(Theme.primarySoft).clipShape(Circle())
            Text(title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
            if !hint.isEmpty {
                Text(hint).font(.system(size: 12)).foregroundStyle(Theme.sub)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity).padding(.vertical, 32)
    }
}

extension View {
    func cardStyle(radius: CGFloat = Radius.card) -> some View {
        self.background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Theme.line, lineWidth: 1))
            .shadow(color: Color.black.opacity(0.07), radius: 14, y: 5)
    }
}

func cuteFont(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}

func styledFont(_ size: CGFloat, style: Int?) -> Font {
    switch style ?? 0 {
    case 1: return .system(size: size, weight: .bold, design: .serif)
    case 2: return .system(size: size, weight: .semibold, design: .monospaced)
    case 3: return .custom("SnellRoundhand-Bold", size: size)
    case 4: return .custom("Georgia-Bold", size: size)
    case 5: return .system(size: size, weight: .heavy, design: .default)
    default: return .system(size: size, weight: .bold, design: .rounded)
    }
}

let fontStyleNames = ["圆体", "衬线", "打字机", "手写体", "杂志体", "粗黑体"]

// MARK: - 自绘贴纸图形（不用 emoji）
struct HeartShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        p.move(to: CGPoint(x: r.midX, y: r.maxY - h * 0.08))
        p.addCurve(to: CGPoint(x: r.minX + w * 0.06, y: r.minY + h * 0.38),
                   control1: CGPoint(x: r.minX + w * 0.28, y: r.minY + h * 0.72),
                   control2: CGPoint(x: r.minX, y: r.minY + h * 0.52))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY + h * 0.30),
                   control1: CGPoint(x: r.minX + w * 0.08, y: r.minY + h * 0.10),
                   control2: CGPoint(x: r.minX + w * 0.38, y: r.minY + h * 0.06))
        p.addCurve(to: CGPoint(x: r.maxX - w * 0.06, y: r.minY + h * 0.38),
                   control1: CGPoint(x: r.minX + w * 0.62, y: r.minY + h * 0.06),
                   control2: CGPoint(x: r.maxX - w * 0.08, y: r.minY + h * 0.10))
        p.addCurve(to: CGPoint(x: r.midX, y: r.maxY - h * 0.08),
                   control1: CGPoint(x: r.maxX, y: r.minY + h * 0.52),
                   control2: CGPoint(x: r.minX + w * 0.72, y: r.minY + h * 0.72))
        return p
    }
}
struct StarShape: Shape {
    var points: Int = 5
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY)
        let outer = min(r.width, r.height) / 2, inner = outer * 0.46
        for i in 0..<(points * 2) {
            let rad = i % 2 == 0 ? outer : inner
            let a = Double(i) * .pi / Double(points) - .pi / 2
            let pt = CGPoint(x: c.x + rad * cos(a), y: c.y + rad * sin(a))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath(); return p
    }
}
struct SparkleShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let cx = r.midX, cy = r.midY, w = r.width / 2, h = r.height / 2, k: CGFloat = 0.18
        p.move(to: CGPoint(x: cx, y: cy - h))
        p.addQuadCurve(to: CGPoint(x: cx + w, y: cy), control: CGPoint(x: cx + w * k, y: cy - h * k))
        p.addQuadCurve(to: CGPoint(x: cx, y: cy + h), control: CGPoint(x: cx + w * k, y: cy + h * k))
        p.addQuadCurve(to: CGPoint(x: cx - w, y: cy), control: CGPoint(x: cx - w * k, y: cy + h * k))
        p.addQuadCurve(to: CGPoint(x: cx, y: cy - h), control: CGPoint(x: cx - w * k, y: cy - h * k))
        return p
    }
}
struct LeafShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + r.width * 0.12, y: r.maxY - r.height * 0.08))
        p.addQuadCurve(to: CGPoint(x: r.maxX - r.width * 0.08, y: r.minY + r.height * 0.10),
                       control: CGPoint(x: r.minX + r.width * 0.10, y: r.minY + r.height * 0.25))
        p.addQuadCurve(to: CGPoint(x: r.minX + r.width * 0.12, y: r.maxY - r.height * 0.08),
                       control: CGPoint(x: r.maxX - r.width * 0.18, y: r.maxY - r.height * 0.12))
        return p
    }
}

struct StickerView: View {
    let kind: String
    var color: Color = Theme.primary
    var size: CGFloat = 44
    var body: some View {
        ZStack {
            switch kind {
            case "heart": HeartShape().fill(color)
            case "star": StarShape().fill(color)
            case "sparkle": SparkleShape().fill(color)
            case "cloud":
                ZStack {
                    Circle().fill(color.opacity(0.85)).frame(width: size * 0.52, height: size * 0.52)
                        .offset(x: -size * 0.20, y: size * 0.10)
                    Circle().fill(color).frame(width: size * 0.62, height: size * 0.62)
                        .offset(x: size * 0.08, y: -size * 0.06)
                    Capsule().fill(color).frame(width: size * 0.88, height: size * 0.34)
                        .offset(y: size * 0.22)
                }
            case "flower":
                ZStack {
                    ForEach(0..<6, id: \.self) { i in
                        Ellipse().fill(color.opacity(0.75))
                            .frame(width: size * 0.34, height: size * 0.52)
                            .offset(y: -size * 0.24)
                            .rotationEffect(.degrees(Double(i) * 60))
                    }
                    Circle().fill(Theme.mustard).frame(width: size * 0.34, height: size * 0.34)
                }
            case "sun":
                ZStack {
                    ForEach(0..<8, id: \.self) { i in
                        Capsule().fill(color).frame(width: size * 0.09, height: size * 0.26)
                            .offset(y: -size * 0.40).rotationEffect(.degrees(Double(i) * 45))
                    }
                    Circle().fill(color).frame(width: size * 0.58, height: size * 0.58)
                    Circle().fill(Color.white.opacity(0.85)).frame(width: size * 0.10, height: size * 0.10)
                        .offset(x: -size * 0.12, y: -size * 0.03)
                    Circle().fill(Color.white.opacity(0.85)).frame(width: size * 0.10, height: size * 0.10)
                        .offset(x: size * 0.12, y: -size * 0.03)
                }
            case "moon":
                ZStack {
                    Circle().fill(color)
                    Circle().fill(Theme.cream).scaleEffect(0.82).offset(x: size * 0.28, y: -size * 0.14)
                }
            case "rainbow":
                ZStack {
                    ForEach(0..<3, id: \.self) { i in
                        Circle().trim(from: 0.5, to: 1.0)
                            .stroke([Theme.primary, Theme.mustard, Theme.sage][i],
                                    style: StrokeStyle(lineWidth: size * 0.13, lineCap: .round))
                            .frame(width: size * (0.95 - CGFloat(i) * 0.26), height: size * (0.95 - CGFloat(i) * 0.26))
                            .offset(y: size * 0.22)
                    }
                }
            case "leaf": LeafShape().fill(color)
            case "cat", "bear":
                ZStack {
                    if kind == "cat" {
                        TriangleShape().fill(color).frame(width: size * 0.34, height: size * 0.34)
                            .offset(x: -size * 0.30, y: -size * 0.36)
                        TriangleShape().fill(color).frame(width: size * 0.34, height: size * 0.34)
                            .offset(x: size * 0.30, y: -size * 0.36)
                    } else {
                        Circle().fill(color).frame(width: size * 0.36, height: size * 0.36)
                            .offset(x: -size * 0.32, y: -size * 0.32)
                        Circle().fill(color).frame(width: size * 0.36, height: size * 0.36)
                            .offset(x: size * 0.32, y: -size * 0.32)
                    }
                    Circle().fill(color)
                    Circle().fill(Theme.ink).frame(width: size * 0.11, height: size * 0.11)
                        .offset(x: -size * 0.18, y: -size * 0.06)
                    Circle().fill(Theme.ink).frame(width: size * 0.11, height: size * 0.11)
                        .offset(x: size * 0.18, y: -size * 0.06)
                    Ellipse().fill(Color.white.opacity(0.9)).frame(width: size * 0.42, height: size * 0.30)
                        .offset(y: size * 0.20)
                    HeartShape().fill(Theme.primary).frame(width: size * 0.16, height: size * 0.15)
                        .offset(y: size * 0.14)
                }
            case "balloon":
                ZStack {
                    Ellipse().fill(color).frame(width: size * 0.72, height: size * 0.86).offset(y: -size * 0.08)
                    TriangleShape().fill(color).frame(width: size * 0.18, height: size * 0.16)
                        .rotationEffect(.degrees(180)).offset(y: size * 0.40)
                }
            case "diamond":
                DiamondShape().fill(color)
            case "circle":
                Circle().stroke(color, lineWidth: size * 0.13)
            default:
                Image(systemName: kind).font(.system(size: size * 0.82, weight: .semibold))
                    .foregroundStyle(color)
            }
        }
        .frame(width: size, height: size)
    }
}
struct TriangleShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath(); return p
    }
}
struct DiamondShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.midY))
        p.closeSubpath(); return p
    }
}
func normalizedSticker(_ raw: String) -> String {
    let known = ["heart","star","sparkle","cloud","flower","sun","moon","rainbow","leaf","cat","bear","balloon","diamond","circle"]
    if known.contains(raw) || raw.contains(".") { return raw }
    return "heart"
}

// 自绘心情脸：5个可区分表情（眉/眼/嘴差异明显）
let moodLabels = ["开心", "平静", "一般", "疲惫", "难过"]
// 旧8档数据映射到新5档：开心/满足/兴奋->开心，平静->平静，一般->一般，疲惫->疲惫，难过/生气->难过
func normalizedMood(_ raw: Int) -> Int {
    switch raw { case 0, 1, 7: return 0; case 2: return 1; case 3: return 2; case 4: return 3; default: return 4 }
}
struct MoodFace: View {
    let index: Int
    var size: CGFloat = 34
    var selected: Bool = false
    var body: some View {
        ZStack {
            Circle().fill(selected ? Theme.primarySoft : Theme.card)
                .overlay(Circle().stroke(selected ? Theme.primary : Theme.line, lineWidth: selected ? 2 : 1))
            brows
            eyes
            mouth
            if index == 0 {
                Circle().fill(Theme.primary.opacity(0.35)).frame(width: size * 0.20, height: size * 0.13)
                    .offset(x: -size * 0.30, y: size * 0.10)
                Circle().fill(Theme.primary.opacity(0.35)).frame(width: size * 0.20, height: size * 0.13)
                    .offset(x: size * 0.30, y: size * 0.10)
            }
        }.frame(width: size, height: size)
    }
    @ViewBuilder var brows: some View {
        if index == 4 {
            // 难过：八字眉
            Capsule().fill(Theme.ink).frame(width: size * 0.20, height: 2)
                .rotationEffect(.degrees(24)).offset(x: -size * 0.17, y: -size * 0.24)
            Capsule().fill(Theme.ink).frame(width: size * 0.20, height: 2)
                .rotationEffect(.degrees(-24)).offset(x: size * 0.17, y: -size * 0.24)
        } else if index == 3 {
            // 疲惫：下垂眉
            Capsule().fill(Theme.ink).frame(width: size * 0.20, height: 2)
                .rotationEffect(.degrees(-14)).offset(x: -size * 0.17, y: -size * 0.22)
            Capsule().fill(Theme.ink).frame(width: size * 0.20, height: 2)
                .rotationEffect(.degrees(14)).offset(x: size * 0.17, y: -size * 0.22)
        }
    }
    @ViewBuilder var eyes: some View {
        switch index {
        case 0:
            // 开心：弯月眼
            Circle().trim(from: 0.55, to: 0.95).stroke(Theme.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: size * 0.20, height: size * 0.20).offset(x: -size * 0.17, y: -size * 0.08)
            Circle().trim(from: 0.55, to: 0.95).stroke(Theme.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: size * 0.20, height: size * 0.20).offset(x: size * 0.17, y: -size * 0.08)
        case 1:
            // 平静：闭眼弧线
            Circle().trim(from: 0.08, to: 0.42).stroke(Theme.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: size * 0.20, height: size * 0.20).offset(x: -size * 0.17, y: -size * 0.16)
            Circle().trim(from: 0.08, to: 0.42).stroke(Theme.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: size * 0.20, height: size * 0.20).offset(x: size * 0.17, y: -size * 0.16)
        case 3:
            // 疲惫：半闭眼横线
            Capsule().fill(Theme.ink).frame(width: size * 0.16, height: 2).offset(x: -size * 0.17, y: -size * 0.10)
            Capsule().fill(Theme.ink).frame(width: size * 0.16, height: 2).offset(x: size * 0.17, y: -size * 0.10)
        default:
            Circle().fill(Theme.ink).frame(width: size * 0.09, height: size * 0.09)
                .offset(x: -size * 0.16, y: -size * 0.10)
            Circle().fill(Theme.ink).frame(width: size * 0.09, height: size * 0.09)
                .offset(x: size * 0.16, y: -size * 0.10)
        }
    }
    @ViewBuilder var mouth: some View {
        switch index {
        case 0:
            // 开心：大笑
            Circle().trim(from: 0.06, to: 0.44).stroke(Theme.ink, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .frame(width: size * 0.48, height: size * 0.48).offset(y: size * 0.02)
        case 1:
            // 平静：小微笑
            Circle().trim(from: 0.16, to: 0.34).stroke(Theme.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: size * 0.36, height: size * 0.36).offset(y: size * 0.06)
        case 3:
            // 疲惫：小圆嘴（打哈欠）
            Circle().stroke(Theme.ink, lineWidth: 2).frame(width: size * 0.16, height: size * 0.16)
                .offset(y: size * 0.18)
        case 4:
            // 难过：下弯嘴
            Circle().trim(from: 0.58, to: 0.92).stroke(Theme.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: size * 0.40, height: size * 0.40).offset(y: size * 0.32)
        default:
            Capsule().fill(Theme.ink).frame(width: size * 0.30, height: 2).offset(y: size * 0.16)
        }
    }
}

// MARK: - 动效（参考手机动效合集：错峰入场/按压缩放/弹出/勾选）
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(response: 0.32, dampingFraction: 0.62), value: configuration.isPressed)
    }
}
struct AppearModifier: ViewModifier {
    let index: Int
    @State private var shown = false
    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 16)
            .scaleEffect(shown ? 1 : 0.97)
            .onAppear {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.82)
                    .delay(min(Double(index) * 0.06, 0.42))) { shown = true }
            }
    }
}
extension View {
    func appearIn(_ index: Int = 0) -> some View { modifier(AppearModifier(index: index)) }
}

// 全局背景：奶油渐变 + 柔和色晕，告别死白底
struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.cream, Theme.primarySoft.opacity(Theme.dark ? 0.5 : 0.55), Theme.cream],
                           startPoint: .top, endPoint: .bottom)
            Circle().fill(Theme.primary.opacity(0.10)).frame(width: 280, height: 280)
                .blur(radius: 60).offset(x: 150, y: -320)
            Circle().fill(Theme.mustard.opacity(0.10)).frame(width: 240, height: 240)
                .blur(radius: 60).offset(x: -160, y: 300)
        }.ignoresSafeArea()
    }
}
func relativeDateText(_ date: Date) -> String {
    let cal = Calendar.current
    if cal.isDateInToday(date) { return "今天" }
    if cal.isDateInYesterday(date) { return "昨天" }
    let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN"); f.dateFormat = "M月d日"
    return f.string(from: date)
}
