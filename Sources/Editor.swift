import SwiftUI
import PhotosUI
import ImageIO

struct PaperBackground: View, Equatable {
    let paper: PaperKind
    var body: some View {
        ZStack {
            paper.base
            Canvas { ctx, size in
                switch paper {
                case .lined, .grid:
                    var p = Path()
                    var y: CGFloat = 44
                    while y < size.height { p.move(to: CGPoint(x: 18, y: y)); p.addLine(to: CGPoint(x: size.width - 18, y: y)); y += 32 }
                    if paper == .grid {
                        var x: CGFloat = 36
                        while x < size.width { p.move(to: CGPoint(x: x, y: 16)); p.addLine(to: CGPoint(x: x, y: size.height - 16)); x += 32 }
                    }
                    ctx.stroke(p, with: .color(paper.accent.opacity(0.22)), lineWidth: 1)
                case .dots:
                    var x: CGFloat = 24
                    while x < size.width {
                        var y: CGFloat = 24
                        while y < size.height {
                            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 6, height: 6)),
                                     with: .color(Theme.primary.opacity(0.20)))
                            y += 38
                        }
                        x += 38
                    }
                case .stars, .hearts:
                    var row = 0
                    var y: CGFloat = 30
                    while y < size.height {
                        var x: CGFloat = row % 2 == 0 ? 26 : 52
                        while x < size.width {
                            let rect = CGRect(x: x - 7, y: y - 7, width: 14, height: 14)
                            let shape = paper == .stars ? StarShape().path(in: rect) : HeartShape().path(in: rect)
                            ctx.fill(shape, with: .color(paper.accent.opacity(0.25)))
                            x += 54
                        }
                        y += 52; row += 1
                    }
                case .wave:
                    var p = Path()
                    var y: CGFloat = 36
                    while y < size.height {
                        p.move(to: CGPoint(x: 0, y: y))
                        var x: CGFloat = 0
                        while x < size.width {
                            p.addQuadCurve(to: CGPoint(x: x + 36, y: y), control: CGPoint(x: x + 18, y: y - 12))
                            x += 36
                        }
                        y += 42
                    }
                    ctx.stroke(p, with: .color(Theme.dustyBlue.opacity(0.28)), lineWidth: 2)
                case .confetti:
                    let cols = [Theme.primary, Theme.mustard, Theme.sage, Theme.dustyBlue]
                    var row = 0
                    var y: CGFloat = 28
                    while y < size.height {
                        var x: CGFloat = row % 2 == 0 ? 24 : 50
                        var k = row
                        while x < size.width {
                            let r = CGRect(x: x, y: y, width: 12, height: 4)
                            ctx.fill(Path(roundedRect: r, cornerRadius: 2), with: .color(cols[k % 4].opacity(0.4)))
                            x += 52; k += 1
                        }
                        y += 46; row += 1
                    }
                case .check:
                    var y: CGFloat = 0; var row = 0
                    while y < size.height {
                        var x: CGFloat = row % 2 == 0 ? 0 : 34
                        while x < size.width {
                            ctx.fill(Path(CGRect(x: x, y: y, width: 34, height: 34)),
                                     with: .color(Theme.primary.opacity(0.10)))
                            x += 68
                        }
                        y += 34; row += 1
                    }
                default:
                    break
                }
            }
        }
    }
}


// 和纸胶带：半透明 + 两端锯齿撕边 + 斜纹，不再像加载条
struct TapeShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let tooth: CGFloat = 4
        let steps = max(2, Int(r.height / 6))
        // 左锯齿边（自上而下）
        p.move(to: CGPoint(x: r.minX + tooth, y: r.minY))
        for i in 1...steps {
            let y = r.minY + r.height * CGFloat(i) / CGFloat(steps)
            p.addLine(to: CGPoint(x: r.minX + (i % 2 == 0 ? tooth : 0), y: y))
        }
        // 底边到右下
        p.addLine(to: CGPoint(x: r.maxX - tooth, y: r.maxY))
        // 右锯齿边（自下而上）
        for i in 1...steps {
            let y = r.maxY - r.height * CGFloat(i) / CGFloat(steps)
            p.addLine(to: CGPoint(x: r.maxX - (i % 2 == 0 ? tooth : 0), y: y))
        }
        p.closeSubpath()
        return p
    }
}

struct TapeView: View {
    let color: Color
    var width: CGFloat = 130
    var height: CGFloat = 32
    var body: some View {
        ZStack {
            TapeShape().fill(color.opacity(0.45))
            Canvas { ctx, size in
                var path = Path()
                var x: CGFloat = -size.height
                while x < size.width {
                    path.move(to: CGPoint(x: x, y: size.height))
                    path.addLine(to: CGPoint(x: x + size.height, y: 0))
                    x += 14
                }
                ctx.stroke(path, with: .color(Color.white.opacity(0.22)), lineWidth: 5)
            }
            .clipShape(TapeShape())
            TapeShape().fill(LinearGradient(colors: [Color.white.opacity(0.28), Color.white.opacity(0.02)],
                                            startPoint: .top, endPoint: .bottom))
            TapeShape().stroke(Color.white.opacity(0.35), lineWidth: 0.8)
        }
        .frame(width: width, height: height)
        .shadow(color: Color.black.opacity(0.06), radius: 2, y: 1)
    }
}

struct ElementContent: View, Equatable {
    let el: JournalElement
    // 不比 imageData 字节，避免每次重绘都 memcmp 大图
    static func == (a: ElementContent, b: ElementContent) -> Bool {
        a.el.id == b.el.id && a.el.kind == b.el.kind && a.el.text == b.el.text
            && a.el.fontSize == b.el.fontSize && a.el.colorIdx == b.el.colorIdx
            && a.el.fontStyle == b.el.fontStyle
            && (a.el.imageData?.count ?? 0) == (b.el.imageData?.count ?? 0)
    }
    // 按实际字形量宽（上限 270 换行），框贴合文字而不是撑满 270
    static func textWidth(_ el: JournalElement) -> CGFloat {
        let size = CGFloat(el.fontSize)
        let font: UIFont
        switch el.fontStyle ?? 0 {
        case 2: font = UIFont.monospacedSystemFont(ofSize: size, weight: .semibold)
        case 3: font = UIFont(name: "SnellRoundhand-Bold", size: size) ?? UIFont.systemFont(ofSize: size, weight: .bold)
        case 4: font = UIFont(name: "Georgia-Bold", size: size) ?? UIFont.systemFont(ofSize: size, weight: .bold)
        default: font = UIFont.systemFont(ofSize: size, weight: .bold)
        }
        let rect = (el.text as NSString).boundingRect(
            with: CGSize(width: 270, height: CGFloat.greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font], context: nil)
        return min(270, max(24, ceil(rect.width) + 6))
    }
    var body: some View {
        switch el.kind {
        case .text:
            Text(el.text)
                .font(styledFont(el.fontSize, style: el.fontStyle))
                .foregroundStyle(Theme.color(el.colorIdx ?? 11))
                .multilineTextAlignment(.center)
                .frame(width: Self.textWidth(el))
                .shadow(color: Theme.color(el.colorIdx ?? 11).opacity(0.18), radius: 3, y: 2)
        case .sticker:
            StickerView(kind: normalizedSticker(el.text), color: Theme.color(el.colorIdx), size: el.fontSize)
                .shadow(color: .black.opacity(0.10), radius: 4, y: 3)
        case .image:
            if let data = el.imageData {
                CachedPhoto(data: data).frame(width: 175, height: 175)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(7).background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                    .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
            } else { Image(systemName: "photo.fill").foregroundStyle(Theme.primary) }
        case .tape:
            TapeView(color: Theme.color(el.colorIdx))
        case .note:
            Text(el.text).font(styledFont(el.fontSize, style: el.fontStyle))
                .foregroundStyle(Color(red: 0.18, green: 0.16, blue: 0.20))
                .padding(14)
                .background(Theme.softColor(el.colorIdx ?? 2))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: .black.opacity(0.10), radius: 6, y: 3)
        case .stamp:
            Text(el.text).font(cuteFont(15)).foregroundStyle(Theme.color(el.colorIdx))
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Theme.card.opacity(0.9))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.color(el.colorIdx), lineWidth: 2))
                .clipShape(RoundedRectangle(cornerRadius: 14))
        case .sketch:
            Image(systemName: "pencil.line").foregroundStyle(Theme.primary)
        }
    }
}

// 照片全局缓存：同步取图、无占位闪烁、降采样，视图重建也不重解码
final class PhotoCache {
    static let shared = PhotoCache()
    private let cache = NSCache<NSString, UIImage>()
    func image(for data: Data) -> UIImage? {
        let key = "\(data.count)-\(data.prefix(64).hashValue)-\(data.suffix(64).hashValue)" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        guard let src = CGImageSourceCreateWithData(data as CFData, nil) else { return UIImage(data: data) }
        let opts: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                     kCGImageSourceThumbnailMaxPixelSize: 700,
                                     kCGImageSourceCreateThumbnailWithTransform: true]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else {
            return UIImage(data: data)
        }
        let img = UIImage(cgImage: cg)
        cache.setObject(img, forKey: key)
        return img
    }
}

struct CachedPhoto: View {
    let data: Data
    var body: some View {
        Group {
            if let image = PhotoCache.shared.image(for: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Theme.cream.overlay(Image(systemName: "photo.fill").foregroundStyle(Theme.primary))
            }
        }
        .clipped()
    }
}

// 单一数据源拖拽：
// - 元素是值类型快照，不用 Binding（旧版 commit 分别写 x/y 两次整本替换，中间帧位置跳变）
// - 拖动中只改 @GestureState 一个偏移，不写数据、不改选中、不触发父视图重渲染
// - 松手一次性提交完整元素（位置+缩放+旋转一起），且禁用隐式动画，提交帧与手势帧位置一致，无重影
// - 尺寸按种类确定性计算，不用 GeometryReader 测量反馈（旧版测量回写引发框尺寸跳变）
// - 无入场 pop 动画（旧版身份重建时会重播缩放/透明度，看起来像闪烁双影）
// 手势互斥锁：同一时间只允许一个元素被拖动/缩放/旋转。
// 普通引用类型不触发父视图重渲染，避免拖动起手顿挫；
// 第二个元素的手势更新时发现锁被占，直接忽略其变换。
final class ElementGestureLock {
    var activeID: UUID?
    var activeKind: String?
    var lastTouch = Date.distantPast
    // 手势被系统取消时 onEnded 可能不来，锁过期自动释放，避免所有元素拖不动
    // kind 区分本体拖动/手柄拖动：同一元素两种手势也不能同时响应
    func claim(_ id: UUID, kind: String = "move") -> Bool {
        if activeID == nil || (activeID == id && activeKind == kind)
            || Date().timeIntervalSince(lastTouch) > 1.2 {
            activeID = id; activeKind = kind; lastTouch = Date(); return true
        }
        return false
    }
    func release(_ id: UUID, kind: String) {
        if activeID == id && activeKind == kind { activeID = nil; activeKind = nil }
    }
}

struct DraggableElement: View {
    let el: JournalElement
    let canvas: CGSize
    var canvasOrigin: CGPoint = .zero
    let selected: Bool
    let lock: ElementGestureLock
    let onSelect: () -> Void
    let onCommit: (JournalElement) -> Void
    var onDoubleTap: () -> Void = {}
    var onDuplicate: () -> Void = {}
    var onDelete: () -> Void = {}
    var onLayer: (Int) -> Void = { _ in }
    var onEdit: () -> Void = {}
    var onGuide: (Bool, Bool) -> Void = { _, _ in }

    struct TransformState: Equatable {
        var translation: CGSize = .zero
        var mag: CGFloat = 1
        var rot: Angle = .zero
    }
    @GestureState private var gesture = TransformState()
    struct HandleState: Equatable {
        var start: CGPoint? = nil
        var mag: CGFloat = 1
        var rot: Angle = .zero
    }
    @GestureState private var handleState = HandleState()
    var dragT: CGSize { gesture.translation }
    var mag: CGFloat { gesture.mag * handleState.mag }
    var rot: Angle { gesture.rot + handleState.rot }
    // 中心吸附：拖到画布中线附近自动吸住，参考线由父视图画
    var snappedX: Bool { gesture.translation != .zero && abs(baseCenter.x + dragT.width - canvas.width / 2) < 8 }
    var snappedY: Bool { gesture.translation != .zero && abs(baseCenter.y + dragT.height - canvas.height / 2) < 8 }

    static func contentSize(_ el: JournalElement) -> CGSize {
        switch el.kind {
        case .image: return CGSize(width: 189, height: 189)
        case .tape: return CGSize(width: 130, height: 32)
        case .sticker: return CGSize(width: el.fontSize, height: el.fontSize)
        case .text:
            let w = ElementContent.textWidth(el)
            let h = (el.text as NSString).boundingRect(
                with: CGSize(width: w, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [.font: UIFont.systemFont(ofSize: CGFloat(el.fontSize), weight: .bold)],
                context: nil).height
            return CGSize(width: w, height: max(CGFloat(el.fontSize) * 1.25, ceil(h) + 4))
        case .note:
            let w = min(240, max(90, CGFloat(el.text.count) * CGFloat(el.fontSize) * 0.7 + 28))
            let lines = max(1, el.text.split(separator: "\n", omittingEmptySubsequences: false).count)
            let wrapped = max(lines, Int(ceil(CGFloat(el.text.count) * CGFloat(el.fontSize) * 0.62 / max(w - 28, 1))))
            return CGSize(width: w, height: CGFloat(el.fontSize) * 1.3 * CGFloat(wrapped) + 28)
        case .stamp:
            return CGSize(width: CGFloat(el.text.count) * 16 + 24, height: 36)
        case .sketch: return CGSize(width: 40, height: 40)
        }
    }

    func clamped(_ pt: CGPoint, scale: Double, rotation: Double) -> CGPoint {
        let cs = Self.contentSize(el)
        let w = cs.width * CGFloat(scale), h = cs.height * CGFloat(scale)
        let r = rotation * Double.pi / 180
        let halfW = (w * CGFloat(abs(cos(r))) + h * CGFloat(abs(sin(r)))) / 2
        let halfH = (w * CGFloat(abs(sin(r))) + h * CGFloat(abs(cos(r)))) / 2
        let loX = min(halfW, canvas.width / 2), hiX = max(canvas.width - halfW, canvas.width / 2)
        let loY = min(halfH, canvas.height / 2), hiY = max(canvas.height - halfH, canvas.height / 2)
        return CGPoint(x: min(max(pt.x, loX), hiX), y: min(max(pt.y, loY), hiY))
    }

    var baseCenter: CGPoint { CGPoint(x: el.x * canvas.width, y: el.y * canvas.height) }
    var liveScale: Double { min(3.5, max(0.25, el.scale * Double(mag))) }
    var liveRotation: Double { el.rotation + rot.degrees }
    var liveCenter: CGPoint {
        var pt = CGPoint(x: baseCenter.x + dragT.width, y: baseCenter.y + dragT.height)
        if snappedX { pt.x = canvas.width / 2 }
        if snappedY { pt.y = canvas.height / 2 }
        return clamped(pt, scale: liveScale, rotation: liveRotation)
    }

    func commit(translation: CGSize, mag: CGFloat, rot: Angle) {
        var e = el
        e.scale = min(3.5, max(0.25, el.scale * Double(mag)))
        e.rotation = el.rotation + rot.degrees
        var pt = CGPoint(x: baseCenter.x + translation.width, y: baseCenter.y + translation.height)
        if abs(pt.x - canvas.width / 2) < 8 { pt.x = canvas.width / 2 }
        if abs(pt.y - canvas.height / 2) < 8 { pt.y = canvas.height / 2 }
        let c = clamped(pt, scale: e.scale, rotation: e.rotation)
        e.x = Double(c.x / canvas.width)
        e.y = Double(c.y / canvas.height)
        onCommit(e)
    }

    var body: some View {
        let cs = Self.contentSize(el)
        ElementContent(el: el).equatable()
            .overlay {
                if selected {
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Theme.primary.opacity(0.85), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                        .padding(-6)
                        .overlay(alignment: .topLeading) { handle.offset(x: -11, y: -11) }
                        .overlay(alignment: .topTrailing) { handle.offset(x: 11, y: -11) }
                        .overlay(alignment: .bottomLeading) { handle.offset(x: -11, y: 11) }
                        .overlay(alignment: .bottomTrailing) { handle.offset(x: 11, y: 11) }
                }
            }
            .compositingGroup()
            .frame(width: cs.width, height: cs.height)
            .contentShape(Rectangle().inset(by: -12))
            .scaleEffect(liveScale)
            .rotationEffect(.degrees(liveRotation))
            .gesture(transformGesture)
            .simultaneousGesture(TapGesture(count: 2).onEnded { onSelect(); onDoubleTap() })
            .onTapGesture { if lock.activeID == nil { onSelect() } }
            .contextMenu {
                if el.kind == .text || el.kind == .note || el.kind == .stamp {
                    Button { onSelect(); onEdit() } label: { Label("改字", systemImage: "pencil") }
                }
                Button { onSelect(); onDuplicate() } label: { Label("复制", systemImage: "doc.on.doc") }
                Button { onSelect(); onLayer(1) } label: { Label("上移一层", systemImage: "arrow.up") }
                Button { onSelect(); onLayer(-1) } label: { Label("下移一层", systemImage: "arrow.down") }
                Button(role: .destructive) { onSelect(); onDelete() } label: { Label("删除", systemImage: "trash") }
            }
            .onChange(of: snappedX) { _, v in onGuide(v, snappedY) }
            .onChange(of: snappedY) { _, v in onGuide(snappedX, v) }
            .offset(x: liveCenter.x - canvas.width / 2,
                    y: liveCenter.y - canvas.height / 2)
            .transaction { $0.animation = nil }
    }

    // 拖拽 + 双指捏合缩放 + 双指旋转同时识别，统一 GestureState、统一提交。
    // 旧版手势挂在 .position 之后，元素命中区撑满整个画布，
    // 两个手指落在不同元素上会同时拖动两个，且捏合被拖拽吞掉。
    var transformGesture: some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .global)
            .simultaneously(with: MagnificationGesture())
            .simultaneously(with: RotationGesture())
            .updating($gesture) { value, state, _ in
                // 互斥：先到先得，锁被其他元素占时本元素不响应
                guard lock.claim(el.id) else { return }
                if let drag = value.first?.first {
                    state.translation = drag.translation
                }
                if let m = value.first?.second {
                    state.mag = m
                }
                if let r = value.second {
                    state.rot = r
                }
            }
            .onChanged { _ in
                // 起手即选中，选中框跟手出现，不等松手
                if lock.activeID == el.id && !selected { onSelect() }
            }
            .onEnded { value in
                onGuide(false, false)
                guard lock.activeID == el.id && lock.activeKind == "move" else { return }
                lock.release(el.id, kind: "move")
                let translation = value.first?.first?.translation ?? gesture.translation
                let m = value.first?.second ?? gesture.mag
                let r = value.second ?? gesture.rot
                if abs(translation.width) > 0.5 || abs(translation.height) > 0.5
                    || m != 1 || r != .zero {
                    commit(translation: translation, mag: m, rot: r)
                }
                onSelect()
            }
    }

    var handle: some View {
        Circle().fill(Color.white)
            .overlay(Circle().stroke(Theme.primary, lineWidth: 2))
            .frame(width: 13, height: 13)
            .contentShape(Circle().inset(by: -14)) // 热区放大，好捏
            .gesture(handleGesture)
    }
    // 拖任意一角：按手指相对元素中心的距离缩放、角度旋转
    var handleGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .updating($handleState) { value, state, _ in
                guard lock.claim(el.id, kind: "handle") else { return }
                let center = CGPoint(x: canvasOrigin.x + baseCenter.x, y: canvasOrigin.y + baseCenter.y)
                let v = CGPoint(x: value.location.x - center.x, y: value.location.y - center.y)
                if state.start == nil { state.start = v }
                guard let start = state.start else { return }
                let startLen = max(20, hypot(start.x, start.y))
                state.mag = hypot(v.x, v.y) / startLen
                state.rot = .radians(atan2(v.y, v.x) - atan2(start.y, start.x))
            }
            .onEnded { _ in
                guard lock.activeID == el.id && lock.activeKind == "handle" else { return }
                lock.release(el.id, kind: "handle")
                if handleState.mag != 1 || handleState.rot != .zero {
                    commit(translation: .zero, mag: handleState.mag, rot: handleState.rot)
                }
                onSelect()
            }
    }
}

let stickerGroups: [(String, [String])] = [
    ("基础", ["heart", "star", "sparkle", "circle", "diamond", "balloon"]),
    ("自然", ["cloud", "sun", "moon", "rainbow", "flower", "leaf"]),
    ("可爱", ["cat", "bear", "pawprint.fill", "hare.fill", "tortoise.fill", "bird.fill"]),
    ("生活", ["camera.fill", "music.note", "book.fill", "airplane", "cup.and.saucer.fill", "gift.fill"]),
    ("标记", ["bookmark.fill", "flag.fill", "pin.fill", "checkmark.seal.fill", "crown.fill", "bolt.fill"])
]

struct EditorView: View {
    @EnvironmentObject var store: Store
    @Binding var journal: Journal
    var initialPage: Int = 0
    @State private var pageIndex: Int = 0
    @State private var stickerColor: Int = 0
    @State private var confirmDeletePage = false
    @State private var pageDir = 1
    @State private var selected: UUID?
    @State private var gestureLock = ElementGestureLock()
    @State private var brushMode = 0 // 0 off, 1 pen, 2 highlighter, 3 eraser
    @State private var brushColor = 0
    @State private var brushWidth: Double = 3
    @State private var currentStroke: [CGPoint] = []
    // 单一面板状态：同一时间只有一个面板，不叠 sheet
    enum Panel: Identifiable {
        case text, stickers, paper, pages, export, editText
        var id: Int {
            switch self {
            case .text: return 0; case .stickers: return 1; case .paper: return 2
            case .pages: return 3; case .export: return 4; case .editText: return 5
            }
        }
    }
    @State private var panel: Panel?
    enum SelectionPanel { case none, color, font }
    @State private var selectionPanel: SelectionPanel = .none
    @State private var guideX = false
    @State private var guideY = false
    @State private var canvasOrigin: CGPoint = .zero
    @State private var photoItem: PhotosPickerItem?
    @State private var undoStack: [Journal] = []
    @State private var redoStack: [Journal] = []
    @State private var editingText = ""
    @State private var exportImage: UIImage?
    @State private var textDraft = ""
    @State private var textColor = 0
    @State private var textStyle = 0
    @State private var textSize: Double = 24
    @FocusState private var textFocused: Bool

    func snapshot() { undoStack.append(journal); if undoStack.count > 40 { undoStack.removeFirst() }; redoStack = [] }
    func haptic() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    func goPage(_ idx: Int) {
        let target = min(max(0, idx), journal.pages.count - 1)
        guard target != pageIndex else { return }
        pageDir = target > pageIndex ? 1 : -1
        selected = nil; selectionPanel = .none; brushMode = 0; panel = nil
        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) { pageIndex = target }
        haptic()
    }
    func duplicateSelected() {
        guard let i = selectedIndex else { return }
        var copy = journal.pages[pageIndex].elements[i]
        copy.id = UUID(); copy.x = min(0.88, copy.x + 0.07); copy.y = min(0.9, copy.y + 0.05)
        addElement(copy)
    }
    func deleteSelected() {
        guard let i = selectedIndex else { return }
        snapshot(); journal.pages[pageIndex].elements.remove(at: i)
        selected = nil; selectionPanel = .none; haptic()
    }
    // 双击：文字类进改字，其余复位缩放旋转
    func doubleTapElement(_ el: JournalElement) {
        if el.kind == .text || el.kind == .note || el.kind == .stamp {
            editingText = el.text; panel = .editText
        } else if let i = journal.pages[pageIndex].elements.firstIndex(where: { $0.id == el.id }) {
            snapshot()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                journal.pages[pageIndex].elements[i].scale = 1
                journal.pages[pageIndex].elements[i].rotation = 0
            }
            haptic()
        }
    }
    func addElement(_ el: JournalElement) {
        snapshot(); var e = el; e.z = (journal.pages[pageIndex].elements.map(\.z).max() ?? 0) + 1
        // 级联落点：连续添加不完全重叠
        let n = journal.pages[pageIndex].elements.count % 5
        if e.kind == .sticker || e.kind == .image || e.kind == .text || e.kind == .note {
            e.x = min(0.82, max(0.18, e.x + Double(n - 2) * 0.045))
            e.y = min(0.85, max(0.15, e.y + Double(n - 2) * 0.035))
        }
        journal.pages[pageIndex].elements.append(e); selected = e.id
        selectionPanel = .none; panel = nil; haptic()
    }
    // 一次性提交完整元素，无动画事务，避免中间帧
    func commitElement(_ e: JournalElement) {
        let pi = min(pageIndex, journal.pages.count - 1)
        guard let i = journal.pages[pi].elements.firstIndex(where: { $0.id == e.id }) else { return }
        if journal.pages[pi].elements[i] != e { snapshot() } // 拖动/缩放/旋转可撤销
        var t = Transaction(); t.disablesAnimations = true
        withTransaction(t) { journal.pages[pi].elements[i] = e }
    }
    var selectedIndex: Int? { guard journal.pages.indices.contains(pageIndex) else { return nil }; return journal.pages[pageIndex].elements.firstIndex(where: { $0.id == selected }) }
    func clampPage() {
        if journal.pages.isEmpty { journal.pages = [JournalPage()] }
        pageIndex = min(max(0, pageIndex), journal.pages.count - 1)
    }
    // 图层移动：先把 z 归一化为 1...n，再和相邻元素交换，z 永不为负、不会掉到纸面后面
    func moveLayer(_ i: Int, direction: Int) {
        snapshot()
        var els = journal.pages[pageIndex].elements
        let order = els.indices.sorted { els[$0].z < els[$1].z }
        for (rank, idx) in order.enumerated() { els[idx].z = rank + 1 }
        guard let pos = order.firstIndex(of: i) else { journal.pages[pageIndex].elements = els; return }
        let target = pos + direction
        guard order.indices.contains(target) else { journal.pages[pageIndex].elements = els; return }
        let other = order[target]
        let tmpZ = els[i].z; els[i].z = els[other].z; els[other].z = tmpZ
        journal.pages[pageIndex].elements = els
    }
    func addPage() {
        snapshot()
        var pg = JournalPage(); pg.paper = journal.pages[pageIndex].paper
        journal.pages.insert(pg, at: pageIndex + 1)
        pageDir = 1; withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { pageIndex += 1 }
        selected = nil
    }
    func deletePage() {
        guard journal.pages.count > 1 else { return }
        snapshot()
        journal.pages.remove(at: pageIndex)
        pageIndex = min(pageIndex, journal.pages.count - 1)
        selected = nil
    }

    @ViewBuilder
    func strokesCanvas(size: CGSize) -> some View {
        Canvas { ctx, s in
            var all = journal.pages[pageIndex].strokes
            if !currentStroke.isEmpty {
                all.append(Stroke(points: currentStroke, width: brushWidth,
                                  eraser: brushMode == 3, colorIdx: brushColor,
                                  highlighter: brushMode == 2))
            }
            for stroke in all {
                guard !stroke.points.isEmpty else { continue }
                let hl = stroke.highlighter ?? false
                let w = stroke.eraser ? 22 : (hl ? max(stroke.width * 4, 14) : stroke.width)
                ctx.blendMode = stroke.eraser ? .clear : .normal // 橡皮真擦除，不涂纸色块
                let color: Color = Theme.color(stroke.colorIdx).opacity(hl ? 0.35 : 0.9)
                if stroke.points.count == 1 {
                    let c = CGPoint(x: stroke.points[0].x * s.width, y: stroke.points[0].y * s.height)
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - w / 2, y: c.y - w / 2, width: w, height: w)),
                             with: .color(color))
                    continue
                }
                var path = Path()
                path.move(to: CGPoint(x: stroke.points[0].x * s.width, y: stroke.points[0].y * s.height))
                for pt in stroke.points.dropFirst() {
                    path.addLine(to: CGPoint(x: pt.x * s.width, y: pt.y * s.height))
                }
                ctx.stroke(path, with: .color(color),
                           style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
            }
            ctx.blendMode = .normal
        }
        .allowsHitTesting(brushMode != 0)
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { v in currentStroke.append(CGPoint(x: min(1, max(0, v.location.x / size.width)), y: min(1, max(0, v.location.y / size.height)))) }
            .onEnded { _ in
                if !currentStroke.isEmpty {
                    snapshot()
                    journal.pages[pageIndex].strokes.append(Stroke(points: currentStroke, width: brushWidth,
                                                  eraser: brushMode == 3, colorIdx: brushColor,
                                                  highlighter: brushMode == 2))
                }
                currentStroke = []
            })
    }

    @ViewBuilder
    func canvasView(size: CGSize) -> some View {
        ZStack {
            PaperBackground(paper: journal.pages[pageIndex].paper).equatable()
                .contentShape(Rectangle())
                // 空白处：点按取消选中，双击加文字，横滑翻页（与元素手势不冲突：元素在上层先吃）
                .simultaneousGesture(TapGesture(count: 2).onEnded {
                    if brushMode == 0 { textDraft = ""; panel = .text }
                })
                .onTapGesture {
                    if brushMode == 0 { selected = nil; selectionPanel = .none; panel = nil }
                }
                .gesture(DragGesture(minimumDistance: 28)
                    .onEnded { v in
                        guard brushMode == 0 else { return }
                        let w = v.translation.width, h = v.translation.height
                        if abs(w) > 70 && abs(w) > abs(h) * 1.6 {
                            goPage(pageIndex + (w < 0 ? 1 : -1))
                        }
                    })
                .zIndex(0)
            strokesCanvas(size: size).zIndex(1)
            // 中心吸附参考线
            if guideX {
                Rectangle().fill(Theme.primary.opacity(0.55)).frame(width: 1)
                    .frame(maxHeight: .infinity).zIndex(2).allowsHitTesting(false)
            }
            if guideY {
                Rectangle().fill(Theme.primary.opacity(0.55)).frame(height: 1)
                    .frame(maxWidth: .infinity).zIndex(2).allowsHitTesting(false)
            }
            ForEach(journal.pages[min(pageIndex, journal.pages.count - 1)].elements) { el in
                DraggableElement(el: el, canvas: size, canvasOrigin: canvasOrigin,
                                 selected: selected == el.id,
                                 lock: gestureLock,
                                 onSelect: { if selected != el.id { selected = el.id; selectionPanel = .none } },
                                 onCommit: commitElement,
                                 onDoubleTap: { doubleTapElement(el) },
                                 onDuplicate: { duplicateSelected() },
                                 onDelete: { deleteSelected() },
                                 onLayer: { dir in if let i = selectedIndex { moveLayer(i, direction: dir) } },
                                 onEdit: { editingText = el.text; panel = .editText },
                                 onGuide: { gx, gy in
                                     if gx != guideX || gy != guideY {
                                         guideX = gx; guideY = gy
                                         if gx || gy { haptic() }
                                     }
                                 })
                    .id(el.id)
                    .allowsHitTesting(brushMode == 0)
                    .zIndex(10 + Double(max(0, el.z)))
            }
        }
        .frame(width: size.width, height: size.height)
        .background(GeometryReader { g in
            Color.clear
                .onAppear { canvasOrigin = g.frame(in: .global).origin }
                .onChange(of: g.frame(in: .global).origin) { _, o in canvasOrigin = o }
        })
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.black.opacity(0.08), radius: 14, y: 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    var selectionBar: some View {
        if brushMode == 0, let i = selectedIndex {
            let el = journal.pages[pageIndex].elements[i]
            VStack(alignment: .leading, spacing: 8) {
                if selectionPanel == .color {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(Array(Theme.palette.enumerated()), id: \.offset) { idx, c in
                                Button {
                                    snapshot()
                                    journal.pages[pageIndex].elements[i].colorIdx = idx
                                    selectionPanel = .none; haptic()
                                } label: {
                                    Circle().fill(c).frame(width: 30, height: 30)
                                        .overlay(Circle().stroke(Theme.ink.opacity((el.colorIdx ?? 0) == idx ? 0.55 : 0), lineWidth: 2.5))
                                }
                            }
                        }.padding(.horizontal, 12).padding(.vertical, 9)
                    }
                    .liquidGlassCapsule()
                    .transition(.opacity.combined(with: .offset(y: 6)))
                }
                if selectionPanel == .font {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Array(fontStyleNames.enumerated()), id: \.offset) { idx, name in
                                Button(name) {
                                    snapshot()
                                    journal.pages[pageIndex].elements[i].fontStyle = idx
                                    selectionPanel = .none; haptic()
                                }
                                .font(styledFont(14, style: idx))
                                .padding(.horizontal, 13).frame(height: 34)
                                .foregroundStyle((el.fontStyle ?? 0) == idx ? .white : Theme.ink)
                                .background((el.fontStyle ?? 0) == idx ? Theme.primary : Theme.cream)
                                .clipShape(Capsule())
                            }
                        }.padding(.horizontal, 10).padding(.vertical, 8)
                    }
                    .liquidGlassCapsule()
                    .transition(.opacity.combined(with: .offset(y: 6)))
                }
                HStack(spacing: 2) {
                    if el.kind == .text || el.kind == .note {
                        barButton("改字", "pencil") { editingText = el.text; panel = .editText }
                        barButton("换色", "paintpalette.fill") {
                            withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                                selectionPanel = selectionPanel == .color ? .none : .color
                            }
                        }
                        barButton("字体", "textformat") {
                            withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                                selectionPanel = selectionPanel == .font ? .none : .font
                            }
                        }
                    } else if el.kind == .sticker || el.kind == .tape || el.kind == .stamp {
                        barButton("换色", "paintpalette.fill") {
                            withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                                selectionPanel = selectionPanel == .color ? .none : .color
                            }
                        }
                        barButton("复制", "doc.on.doc.fill") { duplicateSelected() }
                        barButton("上移", "arrow.up.circle.fill") { moveLayer(i, direction: 1) }
                        barButton("下移", "arrow.down.circle.fill") { moveLayer(i, direction: -1) }
                    } else {
                        barButton("复制", "doc.on.doc.fill") { duplicateSelected() }
                        barButton("上移", "arrow.up.circle.fill") { moveLayer(i, direction: 1) }
                        barButton("下移", "arrow.down.circle.fill") { moveLayer(i, direction: -1) }
                    }
                    barButton("删除", "trash.fill") { deleteSelected() }
                }
                .padding(.horizontal, 8).padding(.vertical, 5)
                .liquidGlassCapsule()
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: el.kind)
            .animation(.spring(response: 0.38, dampingFraction: 0.85), value: selectionPanel)
            .transition(.opacity.combined(with: .offset(y: 8)))
        }
    }

    func barButton(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold))
                .foregroundStyle(title == "删除" ? Theme.primary : Theme.ink)
                .frame(width: 36, height: 36)
                .background(Theme.cream).clipShape(Circle())
        }
        .accessibilityLabel(title)
    }

    // 悬浮液态玻璃胶囊工具栏（参考醒图/Canva悬浮工具坞 + iOS26 Liquid Glass）：
    // 不贴底白条，居中悬浮、线性图标统一、选中态胶囊高亮
    // 工具栏与涂鸦条二选一占同一位置：进涂鸦整条变画笔控制，不再弹窗+浮标两层
    @ViewBuilder
    var toolBar: some View {
        if brushMode != 0 {
            brushBar
        } else {
            HStack(spacing: 2) {
                tool("文字", "textformat", active: panel == .text) {
                    textDraft = ""; panel = panel == .text ? nil : .text
                }
                PhotosPicker(selection: $photoItem, matching: .images) {
                    toolLabel("照片", "photo", active: false)
                }
                tool("贴纸", "heart", active: panel == .stickers) {
                    panel = panel == .stickers ? nil : .stickers
                }
                tool("涂鸦", "paintbrush.pointed", active: false) {
                    selected = nil; selectionPanel = .none; panel = nil
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { brushMode = 1 }
                    haptic()
                }
                tool("背景", "paintpalette", active: panel == .paper) {
                    panel = panel == .paper ? nil : .paper
                }
            }
            .padding(.horizontal, 6).padding(.vertical, 6)
            .liquidGlassCapsule()
            .padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 8)
            .frame(maxWidth: .infinity)
            .transition(.opacity.combined(with: .offset(y: 10)))
        }
    }

    var brushBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                brushModeChip("画笔", "pencil.tip", 1)
                brushModeChip("荧光", "highlighter", 2)
                brushModeChip("橡皮", "eraser.fill", 3)
                Spacer()
                Button("清空") { snapshot(); journal.pages[pageIndex].strokes = [] }
                    .font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.sub)
                Button("完成") {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { brushMode = 0 }
                    haptic()
                }
                .font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                .padding(.horizontal, 16).frame(height: 34)
                .background(Theme.primary).clipShape(Capsule())
            }
            HStack(spacing: 10) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 9) {
                        ForEach(Array(Theme.palette.enumerated()), id: \.offset) { idx, c in
                            Button { brushColor = idx; if brushMode == 3 { brushMode = 1 } } label: {
                                Circle().fill(c).frame(width: 28, height: 28)
                                    .overlay(Circle().stroke(Theme.ink.opacity(brushColor == idx && brushMode != 3 ? 0.55 : 0), lineWidth: 2.5))
                            }
                        }
                    }
                }
                Slider(value: $brushWidth, in: 1...10, step: 0.5).tint(Theme.primary).frame(width: 96)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .liquidGlassCapsule()
        .padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .transition(.opacity.combined(with: .offset(y: 10)))
    }

    func brushModeChip(_ title: String, _ icon: String, _ mode: Int) -> some View {
        Button { brushMode = mode; haptic() } label: {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 13, weight: .semibold))
                Text(title).font(.system(size: 13, weight: .bold))
            }
            .padding(.horizontal, 12).frame(height: 34)
            .foregroundStyle(brushMode == mode ? .white : Theme.ink)
            .background(brushMode == mode ? Theme.primary : Theme.cream)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    func toolLabel(_ title: String, _ icon: String, active: Bool) -> some View {
        VStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: active ? .semibold : .regular))
            Text(title).font(.system(size: 10, weight: active ? .bold : .medium))
        }
        .foregroundStyle(active ? Theme.primary : Theme.ink)
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(active ? Theme.primarySoft : Color.clear)
        .clipShape(Capsule())
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: active)
    }
    func tool(_ title: String, _ icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) { toolLabel(title, icon, active: active) }
            .buttonStyle(.plain)
    }

    var pagesSheet: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 4), spacing: 16) {
                    ForEach(Array(journal.pages.enumerated()), id: \.element.id) { idx, pg in
                        Button { goPage(idx) } label: {
                            VStack(spacing: 5) {
                                PaperBackground(paper: pg.paper)
                                    .aspectRatio(0.75, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .overlay(RoundedRectangle(cornerRadius: 10)
                                        .stroke(idx == pageIndex ? Theme.primary : Theme.line,
                                                lineWidth: idx == pageIndex ? 2.5 : 1))
                                Text("第 \(idx + 1) 页").font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(idx == pageIndex ? Theme.primary : Theme.sub)
                            }
                        }
                    }
                    Button { panel = nil; addPage() } label: {
                        VStack(spacing: 5) {
                            Image(systemName: "plus").font(.system(size: 20, weight: .bold))
                                .foregroundStyle(Theme.primary)
                                .frame(maxWidth: .infinity).aspectRatio(0.75, contentMode: .fit)
                                .background(Theme.primarySoft)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            Text("加一页").font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.primary)
                        }
                    }
                }
                .padding(20)
                if journal.pages.count > 1 {
                    Button(role: .destructive) { panel = nil; confirmDeletePage = true } label: {
                        Label("删除当前页", systemImage: "trash")
                            .font(.system(size: 14, weight: .bold))
                    }.padding(.bottom, 20)
                }
            }
            .background(Theme.cream)
            .navigationTitle("全部页面").navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
    }

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geo in
                let w: CGFloat = min(geo.size.width - 32, (geo.size.height - 24) * 0.75)
                canvasView(size: CGSize(width: w, height: w / 0.75))
                    .id(pageIndex)
                    .transition(.asymmetric(
                        insertion: .move(edge: pageDir > 0 ? .trailing : .leading).combined(with: .opacity),
                        removal: .move(edge: pageDir > 0 ? .leading : .trailing).combined(with: .opacity)))
            }
            .animation(.spring(response: 0.52, dampingFraction: 0.86), value: pageIndex)
            toolBar
        }
        .background(AppBackground())
        .overlay(alignment: .bottom) {
            selectionBar
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.bottom, 80)
        }
        .toolbar(.hidden, for: .tabBar)
        .onAppear { store.tabBarHideCount += 1 }
        .onDisappear { store.tabBarHideCount = max(0, store.tabBarHideCount - 1) }
        .toolbarBackground(Theme.cream, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .onAppear { pageIndex = initialPage; clampPage() }
        .onChange(of: journal.pages.count) { _, _ in clampPage() }
        .alert("删除这一页？", isPresented: $confirmDeletePage) {
            Button("取消", role: .cancel) {}
            Button("删除", role: .destructive) { deletePage() }
        } message: { Text("第 \(pageIndex + 1) 页的内容会一起删掉。") }
        .navigationTitle(journal.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 2) {
                    Button { goPage(pageIndex - 1) } label: {
                        Image(systemName: "chevron.left").font(.system(size: 12, weight: .bold))
                            .frame(width: 28, height: 36)
                    }.disabled(pageIndex == 0)
                    Button { panel = .pages } label: {
                        VStack(spacing: 1) {
                            Text(journal.title).font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.ink).lineLimit(1)
                            Text("第 \(pageIndex + 1) / \(journal.pages.count) 页")
                                .font(.system(size: 10, weight: .medium)).foregroundStyle(Theme.sub)
                        }
                    }
                    Button { goPage(pageIndex + 1) } label: {
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
                            .frame(width: 28, height: 36)
                    }.disabled(pageIndex >= journal.pages.count - 1)
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { if let last = undoStack.popLast() { redoStack.append(journal); journal = last; selected = nil; selectionPanel = .none; clampPage(); haptic() } } label: {
                    Image(systemName: "arrow.uturn.backward")
                }.disabled(undoStack.isEmpty)
                Button { if let next = redoStack.popLast() { undoStack.append(journal); journal = next; selected = nil; selectionPanel = .none; clampPage(); haptic() } } label: {
                    Image(systemName: "arrow.uturn.forward")
                }.disabled(redoStack.isEmpty)
                Button { selected = nil; selectionPanel = .none; exportImage = renderExport(); if exportImage != nil { panel = .export } } label: {
                    Image(systemName: "square.and.arrow.up.fill")
                }.accessibilityLabel("导出分享")
            }
        }
        .sheet(item: $panel) { which in
            switch which {
            case .pages: pagesSheet
            case .text: textSheet
            case .stickers: stickerSheet
            case .paper: paperSheet
            case .export: exportSheet
            case .editText: editTextSheet
            }
        }
        .onChange(of: photoItem) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self) {
                    // 压缩后再存，避免原图塞爆 JSON 导致保存卡顿
                    let small = Self.downscaledJPEG(data) ?? data
                    addElement(JournalElement(kind: .image, y: 0.45, imageData: small))
                }
                photoItem = nil // 允许重复选同一张
            }
        }
    }

    var textSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    TextField("写点什么…", text: $textDraft, axis: .vertical)
                        .focused($textFocused)
                        .onAppear { textFocused = true }
                        .font(styledFont(textSize, style: textStyle))
                        .foregroundStyle(Theme.color(textColor))
                        .padding(16).background(Theme.cream)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                    Text("字体").font(cuteFont(16)).foregroundStyle(Theme.ink)
                    ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(fontStyleNames.enumerated()), id: \.offset) { idx, name in
                            Button(name) { textStyle = idx }
                                .font(styledFont(15, style: idx))
                                .padding(.horizontal, 14).frame(height: 38)
                                .foregroundStyle(textStyle == idx ? .white : Theme.ink)
                                .background(textStyle == idx ? Theme.primary : Theme.cream)
                                .clipShape(Capsule())
                        }
                    }
                    }
                    Text("颜色").font(cuteFont(16)).foregroundStyle(Theme.ink)
                    ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(Theme.palette.enumerated()), id: \.offset) { idx, c in
                            Button { textColor = idx } label: {
                                Circle().fill(c).frame(width: 34, height: 34)
                                    .overlay(Circle().stroke(Theme.ink.opacity(textColor == idx ? 0.5 : 0), lineWidth: 2.5))
                            }
                        }
                    }
                    }
                    HStack {
                        Text("字号 \(Int(textSize))").font(cuteFont(16)).foregroundStyle(Theme.ink)
                        Slider(value: $textSize, in: 14...44, step: 1).tint(Theme.primary)
                    }
                    Button("贴到手账上") {
                        if !textDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            addElement(JournalElement(kind: .text, text: textDraft, y: 0.4,
                                                      fontSize: textSize, colorIdx: textColor, fontStyle: textStyle))
                        }
                        panel = nil
                    }
                    .font(cuteFont(17)).frame(maxWidth: .infinity).frame(height: 52)
                    .foregroundStyle(.white).background(Theme.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 26))
                    Button("做成便签贴纸") {
                        if !textDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            addElement(JournalElement(kind: .note, text: textDraft, y: 0.6,
                                                      fontSize: min(textSize, 20), colorIdx: textColor, fontStyle: textStyle))
                        }
                        panel = nil
                    }
                    .font(cuteFont(15)).frame(maxWidth: .infinity).frame(height: 46)
                    .foregroundStyle(Theme.primary).background(Theme.primarySoft)
                    .clipShape(RoundedRectangle(cornerRadius: 23))
                }
                .padding(20)
            }
            .background(Theme.card)
            .navigationTitle("添加文字").navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
    }

    var stickerSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("贴纸颜色").font(cuteFont(16)).foregroundStyle(Theme.ink)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(Array(Theme.palette.enumerated()), id: \.offset) { idx, c in
                                Button { stickerColor = idx } label: {
                                    Circle().fill(c).frame(width: 34, height: 34)
                                        .overlay(Circle().stroke(Theme.ink.opacity(stickerColor == idx ? 0.55 : 0), lineWidth: 2.5))
                                }
                            }
                        }
                    }
                    ForEach(Array(stickerGroups.enumerated()), id: \.offset) { _, group in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(group.0).font(cuteFont(16)).foregroundStyle(Theme.ink)
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 0), spacing: 10), count: 6), spacing: 10) {
                                ForEach(Array(group.1.enumerated()), id: \.offset) { idx, s in
                                    Button {
                                        addElement(JournalElement(kind: .sticker, text: s,
                                                                  x: Double.random(in: 0.25...0.75),
                                                                  y: Double.random(in: 0.25...0.7),
                                                                  rotation: Double.random(in: -12...12),
                                                                  fontSize: 52, colorIdx: stickerColor))
                                        panel = nil
                                    } label: {
                                        StickerView(kind: s, color: Theme.color(stickerColor), size: 36)
                                            .frame(maxWidth: .infinity).frame(height: 56)
                                            .background(Theme.cream).clipShape(RoundedRectangle(cornerRadius: 16))
                                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
                                    }.buttonStyle(PressableStyle())
                                }
                            }
                        }
                    }
                    Text("胶带").font(cuteFont(16)).foregroundStyle(Theme.ink)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 0), spacing: 8), count: 7), spacing: 8) {
                        ForEach(0..<7, id: \.self) { idx in
                            Button {
                                addElement(JournalElement(kind: .tape, y: 0.15, rotation: -4, colorIdx: idx))
                                panel = nil
                            } label: {
                                TapeView(color: Theme.palette[idx], width: 36, height: 24)
                                    .rotationEffect(.degrees(-4))
                                    .frame(maxWidth: .infinity).frame(height: 34)
                                    .clipped()
                            }
                        }
                    }
                }
                .padding(.horizontal, 20).padding(.vertical, 20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Theme.card)
            .navigationTitle("贴纸库").navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
    }

    var paperSheet: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14),
                                    GridItem(.flexible(), spacing: 14)], spacing: 14) {
                    ForEach(PaperKind.allCases) { p in
                        Button { snapshot(); journal.pages[pageIndex].paper = p; panel = nil } label: {
                            VStack(spacing: 8) {
                                PaperBackground(paper: p)
                                    .aspectRatio(0.75, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .overlay(RoundedRectangle(cornerRadius: 16)
                                        .stroke(journal.pages[pageIndex].paper == p ? Theme.primary : Theme.line, lineWidth: journal.pages[pageIndex].paper == p ? 3 : 1))
                                Text(p.rawValue).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.ink)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Theme.card)
            .navigationTitle("背景纸").navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
    }

    var editTextSheet: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TextField("文字", text: $editingText, axis: .vertical)
                    .focused($textFocused)
                    .onAppear { textFocused = true }
                    .font(cuteFont(18))
                    .padding(16).background(Theme.cream)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                Button("保存") {
                    let t = editingText.trimmingCharacters(in: .whitespacesAndNewlines)
                    if let i = selectedIndex, !t.isEmpty {
                        snapshot(); journal.pages[pageIndex].elements[i].text = t
                    }
                    panel = nil
                }
                .buttonStyle(PrimaryButtonStyle())
                Spacer()
            }
            .padding(20).background(Theme.card)
            .navigationTitle("修改文字").navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.height(280)]).presentationDragIndicator(.visible)
    }

    @ViewBuilder
    var exportSheet: some View {
        if let img = exportImage {
            VStack(spacing: 16) {
                Image(uiImage: img).resizable().scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(color: Color.black.opacity(0.08), radius: 12, y: 6)
                ShareLink(item: Image(uiImage: img),
                          preview: SharePreview(journal.title, image: Image(uiImage: img))) {
                    Label("分享图片", systemImage: "square.and.arrow.up.fill")
                        .font(cuteFont(17)).frame(maxWidth: .infinity).frame(height: 52)
                        .foregroundStyle(.white).background(Theme.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 26))
                }
            }.padding(20).background(Theme.cream)
        }
    }

    static func downscaledJPEG(_ data: Data) -> Data? {
        guard let img = UIImage(data: data) else { return nil }
        let maxSide: CGFloat = 1200
        let scale = min(1, maxSide / max(img.size.width, img.size.height))
        if scale >= 1 { return img.jpegData(compressionQuality: 0.82) }
        let size = CGSize(width: img.size.width * scale, height: img.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        let resized = renderer.image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        return resized.jpegData(compressionQuality: 0.82)
    }
    @MainActor func renderExport() -> UIImage? {
        let size = CGSize(width: 750, height: 1000)
        // 导出比例与编辑画布一致（画布宽约343 -> 750），涂鸦在元素下层与编辑一致
        let k: CGFloat = 750.0 / 343.0
        let view = ZStack {
            PaperBackground(paper: journal.pages[pageIndex].paper)
            Canvas { ctx, s in
                for stroke in journal.pages[pageIndex].strokes where !stroke.points.isEmpty {
                    let hl = stroke.highlighter ?? false
                    let w = stroke.eraser ? 22 * k : (hl ? max(stroke.width * 4, 14) * k : stroke.width * k)
                    ctx.blendMode = stroke.eraser ? .clear : .normal
                    let color: Color = Theme.color(stroke.colorIdx).opacity(hl ? 0.35 : 0.9)
                    if stroke.points.count == 1 {
                        let c = CGPoint(x: stroke.points[0].x * s.width, y: stroke.points[0].y * s.height)
                        ctx.fill(Path(ellipseIn: CGRect(x: c.x - w / 2, y: c.y - w / 2, width: w, height: w)), with: .color(color))
                        continue
                    }
                    var path = Path()
                    path.move(to: CGPoint(x: stroke.points[0].x * s.width, y: stroke.points[0].y * s.height))
                    for pt in stroke.points.dropFirst() {
                        path.addLine(to: CGPoint(x: pt.x * s.width, y: pt.y * s.height))
                    }
                    ctx.stroke(path, with: .color(color),
                               style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
                }
                ctx.blendMode = .normal
            }
            ForEach(journal.pages[pageIndex].elements.sorted(by: { $0.z < $1.z })) { el in
                ElementContent(el: el).scaleEffect(el.scale * k).rotationEffect(.degrees(el.rotation))
                    .position(x: el.x * size.width, y: el.y * size.height)
            }
        }.frame(width: size.width, height: size.height)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        return renderer.uiImage
    }
}
