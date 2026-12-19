import SwiftUI

enum PaperKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case lined = "横线纸", grid = "格子纸", kraft = "牛皮纸", plain = "米白纸"
    var id: String { rawValue }
}
enum ElementKind: String, Codable, Hashable { case text, image, tape, note, stamp, sketch }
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
    var serif: Bool = true
    var imageData: Data? = nil
}
struct Stroke: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var points: [CGPoint] = []
    var width: Double = 2.5
    var eraser: Bool = false
}
struct Journal: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var title: String
    var created = Date()
    var updated = Date()
    var paper: PaperKind = .lined
    var elements: [JournalElement] = []
    var strokes: [Stroke] = []
    var page: Int = 1
}
struct TemplateItem: Identifiable {
    let id = UUID(); let name: String; let category: String; let desc: String; let users: String; let free: Bool; let paper: PaperKind; let lines: [String]
}
struct DiscoverPost: Identifiable {
    let id: Int; let title: String; let author: String; let body: String; let tag: String; let likes: Int
}

enum Theme {
    static let paper = Color(red: 0.965, green: 0.945, blue: 0.906) // F6F1E7
    static let kraft = Color(red: 0.847, green: 0.765, blue: 0.647) // D8C3A5
    static let ink = Color(red: 0.29, green: 0.247, blue: 0.208) // 4A3F35
    static let sage = Color(red: 0.486, green: 0.545, blue: 0.478) // 7C8B7A
    static let secondary = Color(red: 0.478, green: 0.435, blue: 0.388) // 7A6F63
    static let border = Color(red: 0.851, green: 0.812, blue: 0.753) // D9CFC0
    static let muted = Color(red: 0.722, green: 0.686, blue: 0.639) // B8AFA3
    static let brick = Color(red: 0.651, green: 0.353, blue: 0.306) // A65A4E
    static let line = border
}
extension View {
    func cardStyle() -> some View {
        self.background(Color.white.opacity(0.35))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.line, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}
func serifFont(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
    .system(size: size, weight: weight, design: .serif)
}
