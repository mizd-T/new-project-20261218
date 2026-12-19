import SwiftUI

enum PaperKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case lined = "横线纸", grid = "格子纸", kraft = "牛皮纸", plain = "奶油纸"
    case pink = "樱花粉", sky = "天空蓝", lemon = "柠檬黄", mint = "薄荷绿"
    case dots = "波点纸", stars = "星星纸", hearts = "爱心纸", lilac = "香芋紫"
    var id: String { rawValue }
    var base: Color {
        switch self {
        case .kraft: return Color(red: 0.93, green: 0.82, blue: 0.66)
        case .pink, .hearts: return Color(red: 1.0, green: 0.90, blue: 0.93)
        case .sky: return Color(red: 0.87, green: 0.94, blue: 1.0)
        case .lemon, .stars: return Color(red: 1.0, green: 0.97, blue: 0.85)
        case .mint: return Color(red: 0.88, green: 0.97, blue: 0.91)
        case .lilac: return Color(red: 0.93, green: 0.89, blue: 1.0)
        case .dots: return Color(red: 1.0, green: 0.94, blue: 0.90)
        default: return Color(red: 1.0, green: 0.98, blue: 0.94)
        }
    }
    var accent: Color {
        switch self {
        case .pink, .hearts: return Theme.pink
        case .sky: return Theme.blue
        case .lemon, .stars: return Theme.yellow
        case .mint: return Theme.green
        case .lilac: return Theme.purple
        default: return Theme.pink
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

struct Journal: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var title: String
    var created = Date()
    var updated = Date()
    var paper: PaperKind = .plain
    var elements: [JournalElement] = []
    var strokes: [Stroke] = []
    var page: Int = 1
    var coverEmoji: String? = nil
    var coverIdx: Int? = nil
}

struct Habit: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var emoji: String = "⭐"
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
    static let cream = Color(red: 1.0, green: 0.98, blue: 0.94)
    static let ink = Color(red: 0.24, green: 0.20, blue: 0.28)
    static let sub = Color(red: 0.55, green: 0.50, blue: 0.60)
    static let pink = Color(red: 1.0, green: 0.45, blue: 0.62)
    static let yellow = Color(red: 1.0, green: 0.78, blue: 0.25)
    static let blue = Color(red: 0.35, green: 0.68, blue: 1.0)
    static let green = Color(red: 0.35, green: 0.85, blue: 0.60)
    static let purple = Color(red: 0.68, green: 0.52, blue: 1.0)
    static let orange = Color(red: 1.0, green: 0.58, blue: 0.35)
    static let palette: [Color] = [pink, orange, yellow, green, blue, purple,
                                   Color(red: 0.95, green: 0.35, blue: 0.45),
                                   Color(red: 0.20, green: 0.75, blue: 0.80), ink]
    static let soft: [Color] = [
        Color(red: 1.0, green: 0.88, blue: 0.92), Color(red: 1.0, green: 0.92, blue: 0.82),
        Color(red: 1.0, green: 0.97, blue: 0.82), Color(red: 0.86, green: 0.97, blue: 0.89),
        Color(red: 0.86, green: 0.93, blue: 1.0), Color(red: 0.92, green: 0.88, blue: 1.0)
    ]
    static func color(_ idx: Int?) -> Color { palette[abs(idx ?? 0) % palette.count] }
    static func softColor(_ idx: Int) -> Color { soft[abs(idx) % soft.count] }
}

extension View {
    func cardStyle(radius: CGFloat = 20) -> some View {
        self.background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .shadow(color: Theme.pink.opacity(0.10), radius: 10, y: 4)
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
    default: return .system(size: size, weight: .bold, design: .rounded)
    }
}

let fontStyleNames = ["圆体", "衬线", "打字机", "手写体"]
