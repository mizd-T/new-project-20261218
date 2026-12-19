import SwiftUI
import PhotosUI

struct PaperBackground: View {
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
                default:
                    break
                }
            }
        }
    }
}

struct ElementContent: View {
    let el: JournalElement
    var body: some View {
        switch el.kind {
        case .text:
            Text(el.text)
                .font(styledFont(el.fontSize, style: el.fontStyle))
                .foregroundStyle(Theme.color(el.colorIdx ?? 8))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 270)
                .shadow(color: Theme.color(el.colorIdx ?? 8).opacity(0.18), radius: 3, y: 2)
        case .sticker:
            StickerView(kind: normalizedSticker(el.text), color: Theme.color(el.colorIdx), size: el.fontSize)
                .shadow(color: .black.opacity(0.10), radius: 4, y: 3)
        case .image:
            if let data = el.imageData, let img = UIImage(data: data) {
                Image(uiImage: img).resizable().scaledToFill().frame(width: 175, height: 175)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(7).background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                    .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
            } else { Image(systemName: "photo.fill").foregroundStyle(Theme.primary) }
        case .tape:
            RoundedRectangle(cornerRadius: 8)
                .fill(Theme.color(el.colorIdx).opacity(0.55))
                .frame(width: 130, height: 32)
                .overlay(HStack(spacing: 9) {
                    ForEach(0..<6, id: \.self) { _ in
                        Circle().fill(Color.white.opacity(0.65)).frame(width: 5, height: 5)
                    }
                })
        case .note:
            Text(el.text).font(styledFont(el.fontSize, style: el.fontStyle))
                .foregroundStyle(Theme.ink)
                .padding(14)
                .background(Theme.softColor(el.colorIdx ?? 2))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: .black.opacity(0.10), radius: 6, y: 3)
        case .stamp:
            Text(el.text).font(cuteFont(15)).foregroundStyle(Theme.color(el.colorIdx))
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Color.white.opacity(0.85))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.color(el.colorIdx), lineWidth: 2))
                .clipShape(RoundedRectangle(cornerRadius: 14))
        case .sketch:
            Image(systemName: "pencil.line").foregroundStyle(Theme.primary)
        }
    }
}

struct DraggableElement: View {
    @Binding var el: JournalElement
    let canvas: CGSize
    let selected: Bool
    let onSelect: () -> Void
    @State private var drag = CGSize.zero
    @State private var popped = false
    @State private var mag: CGFloat = 1
    @State private var rot: Angle = .zero
    var body: some View {
        ElementContent(el: el)
            .scaleEffect(el.scale * mag * (popped ? 1 : 0.3))
            .opacity(popped ? 1 : 0)
            .onAppear { withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { popped = true } }
            .rotationEffect(.degrees(el.rotation) + rot)
            .padding(10)
            .overlay(selected ? RoundedRectangle(cornerRadius: 16)
                        .stroke(Theme.primary, style: StrokeStyle(lineWidth: 2, dash: [6, 4])) : nil)
            .position(x: el.x * canvas.width + drag.width, y: el.y * canvas.height + drag.height)
            .onTapGesture { onSelect() }
            .gesture(
                DragGesture(minimumDistance: 2)
                    .onChanged { v in onSelect(); drag = v.translation }
                    .onEnded { v in
                        el.x = min(0.96, max(0.04, el.x + v.translation.width / canvas.width))
                        el.y = min(0.97, max(0.03, el.y + v.translation.height / canvas.height))
                        drag = .zero
                    }
                    .simultaneously(with: MagnificationGesture()
                        .onChanged { mag = $0 }
                        .onEnded { el.scale = min(3.5, max(0.25, el.scale * $0)); mag = 1 })
                    .simultaneously(with: RotationGesture()
                        .onChanged { rot = $0 }
                        .onEnded { el.rotation += $0.degrees; rot = .zero })
            )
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
    @Binding var journal: Journal
    @State private var selected: UUID?
    @State private var brushMode = 0 // 0 off, 1 pen, 2 highlighter, 3 eraser
    @State private var brushColor = 0
    @State private var brushWidth: Double = 3
    @State private var currentStroke: [CGPoint] = []
    @State private var showText = false
    @State private var showStickers = false
    @State private var showPaper = false
    @State private var showBrush = false
    @State private var photoItem: PhotosPickerItem?
    @State private var undoStack: [Journal] = []
    @State private var redoStack: [Journal] = []
    @State private var editingText = ""
    @State private var showEditText = false
    @State private var exportImage: UIImage?
    @State private var showExport = false
    @State private var textDraft = ""
    @State private var textColor = 0
    @State private var textStyle = 0
    @State private var textSize: Double = 24

    func snapshot() { undoStack.append(journal); if undoStack.count > 40 { undoStack.removeFirst() }; redoStack = [] }
    func addElement(_ el: JournalElement) {
        snapshot(); var e = el; e.z = (journal.elements.map(\.z).max() ?? 0) + 1
        journal.elements.append(e); selected = e.id
    }
    var selectedIndex: Int? { journal.elements.firstIndex(where: { $0.id == selected }) }

    @ViewBuilder
    func strokesCanvas(size: CGSize) -> some View {
        Canvas { ctx, s in
            var all = journal.strokes
            if !currentStroke.isEmpty {
                all.append(Stroke(points: currentStroke, width: brushWidth,
                                  eraser: brushMode == 3, colorIdx: brushColor,
                                  highlighter: brushMode == 2))
            }
            for stroke in all {
                guard stroke.points.count > 1 else { continue }
                var path = Path()
                path.move(to: CGPoint(x: stroke.points[0].x * s.width, y: stroke.points[0].y * s.height))
                for pt in stroke.points.dropFirst() {
                    path.addLine(to: CGPoint(x: pt.x * s.width, y: pt.y * s.height))
                }
                let hl = stroke.highlighter ?? false
                let color: Color = stroke.eraser ? journal.paper.base
                    : Theme.color(stroke.colorIdx).opacity(hl ? 0.35 : 0.9)
                let w = stroke.eraser ? 22 : (hl ? max(stroke.width * 4, 14) : stroke.width)
                ctx.stroke(path, with: .color(color),
                           style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
            }
        }
        .allowsHitTesting(brushMode != 0)
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { v in currentStroke.append(CGPoint(x: v.location.x / size.width, y: v.location.y / size.height)) }
            .onEnded { _ in
                if currentStroke.count > 1 {
                    snapshot()
                    journal.strokes.append(Stroke(points: currentStroke, width: brushWidth,
                                                  eraser: brushMode == 3, colorIdx: brushColor,
                                                  highlighter: brushMode == 2))
                }
                currentStroke = []
            })
    }

    @ViewBuilder
    func canvasView(size: CGSize) -> some View {
        ZStack {
            PaperBackground(paper: journal.paper)
            ForEach($journal.elements) { $el in
                DraggableElement(el: $el, canvas: size, selected: selected == el.id) { selected = el.id }
                    .zIndex(Double(el.z))
            }
            strokesCanvas(size: size)
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.black.opacity(0.08), radius: 14, y: 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onTapGesture { if brushMode == 0 { selected = nil } }
    }

    @ViewBuilder
    var selectionBar: some View {
        if let i = selectedIndex {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    if journal.elements[i].kind == .sticker {
                        barButton("换色", "paintpalette.fill") {
                            snapshot()
                            journal.elements[i].colorIdx = ((journal.elements[i].colorIdx ?? 0) + 1) % Theme.palette.count
                        }
                        barButton("放大", "plus.magnifyingglass") { snapshot(); journal.elements[i].fontSize += 6 }
                        barButton("缩小", "minus.magnifyingglass") {
                            snapshot(); journal.elements[i].fontSize = max(20, journal.elements[i].fontSize - 6)
                        }
                    }
                    if journal.elements[i].kind == .text || journal.elements[i].kind == .note {
                        barButton("改字", "pencil") { editingText = journal.elements[i].text; showEditText = true }
                        barButton("换色", "paintpalette.fill") {
                            snapshot()
                            journal.elements[i].colorIdx = ((journal.elements[i].colorIdx ?? 0) + 1) % Theme.palette.count
                        }
                        barButton("字体", "textformat") {
                            snapshot()
                            journal.elements[i].fontStyle = ((journal.elements[i].fontStyle ?? 0) + 1) % fontStyleNames.count
                        }
                        barButton("放大", "plus.magnifyingglass") { snapshot(); journal.elements[i].fontSize += 3 }
                        barButton("缩小", "minus.magnifyingglass") {
                            snapshot(); journal.elements[i].fontSize = max(11, journal.elements[i].fontSize - 3)
                        }
                    }
                    barButton("复制", "doc.on.doc.fill") {
                        var copy = journal.elements[i]
                        copy.id = UUID(); copy.x = min(0.9, copy.x + 0.07); copy.y = min(0.92, copy.y + 0.05)
                        addElement(copy)
                    }
                    barButton("上移", "arrow.up.circle.fill") { snapshot(); journal.elements[i].z += 10 }
                    barButton("下移", "arrow.down.circle.fill") { snapshot(); journal.elements[i].z -= 10 }
                    barButton("删除", "trash.fill") { snapshot(); journal.elements.remove(at: i); selected = nil }
                }
                .padding(.horizontal, 16)
            }
            .padding(.vertical, 8)
        }
    }

    func barButton(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.primary)
        }
    }

    var toolBar: some View {
        HStack(spacing: 0) {
            tool("文字", "textformat", Theme.primary) { textDraft = ""; showText = true }
            PhotosPicker(selection: $photoItem, matching: .images) {
                toolLabel("照片", "photo.fill", Theme.ink)
            }
            tool("贴纸", "heart.fill", Theme.ink) { showStickers = true }
            tool(brushMode == 0 ? "涂鸦" : "涂鸦中", "paintbrush.pointed.fill", brushMode == 0 ? Theme.ink : Theme.primary) { showBrush = true }
            tool("背景", "paintpalette.fill", Theme.ink) { showPaper = true }
        }
        .padding(.vertical, 10)
        .background(Color.white)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    func toolLabel(_ title: String, _ icon: String, _ color: Color) -> some View {
        VStack(spacing: 3) {
            Image(systemName: icon).font(.system(size: 21)).foregroundStyle(color)
            Text(title).font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.ink)
        }.frame(maxWidth: .infinity)
    }
    func tool(_ title: String, _ icon: String, _ color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) { toolLabel(title, icon, color) }
    }

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geo in
                let w: CGFloat = min(geo.size.width - 24, (geo.size.height - 12) * 0.75)
                canvasView(size: CGSize(width: w, height: w / 0.75))
            }
            selectionBar
            toolBar
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle(journal.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { if let last = undoStack.popLast() { redoStack.append(journal); journal = last } } label: {
                    Image(systemName: "arrow.uturn.backward")
                }.disabled(undoStack.isEmpty)
                Button { if let next = redoStack.popLast() { undoStack.append(journal); journal = next } } label: {
                    Image(systemName: "arrow.uturn.forward")
                }.disabled(redoStack.isEmpty)
                Button { exportImage = renderExport(); showExport = exportImage != nil } label: {
                    Image(systemName: "square.and.arrow.up.fill")
                }.accessibilityLabel("导出分享")
            }
        }
        .sheet(isPresented: $showText) { textSheet }
        .sheet(isPresented: $showStickers) { stickerSheet }
        .sheet(isPresented: $showPaper) { paperSheet }
        .sheet(isPresented: $showBrush) { brushSheet }
        .alert("修改文字", isPresented: $showEditText) {
            TextField("文字", text: $editingText)
            Button("取消", role: .cancel) {}
            Button("保存") { if let i = selectedIndex { snapshot(); journal.elements[i].text = editingText } }
        }
        .sheet(isPresented: $showExport) { exportSheet }
        .onChange(of: photoItem) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self) {
                    addElement(JournalElement(kind: .image, y: 0.45, imageData: data))
                }
            }
        }
    }

    var textSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    TextField("写点什么…", text: $textDraft, axis: .vertical)
                        .font(styledFont(textSize, style: textStyle))
                        .foregroundStyle(Theme.color(textColor))
                        .padding(16).background(Theme.cream)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                    Text("字体").font(cuteFont(16)).foregroundStyle(Theme.ink)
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
                    Text("颜色").font(cuteFont(16)).foregroundStyle(Theme.ink)
                    HStack(spacing: 10) {
                        ForEach(Array(Theme.palette.enumerated()), id: \.offset) { idx, c in
                            Button { textColor = idx } label: {
                                Circle().fill(c).frame(width: 34, height: 34)
                                    .overlay(Circle().stroke(Theme.ink.opacity(textColor == idx ? 0.5 : 0), lineWidth: 2.5))
                            }
                        }
                    }
                    HStack {
                        Text("字号 \(Int(textSize))").font(cuteFont(16)).foregroundStyle(Theme.ink)
                        Slider(value: $textSize, in: 14...44, step: 1).tint(Theme.primary)
                    }
                    Button("贴到手账上") {
                        if !textDraft.isEmpty {
                            addElement(JournalElement(kind: .text, text: textDraft, y: 0.4,
                                                      fontSize: textSize, colorIdx: textColor, fontStyle: textStyle))
                        }
                        showText = false
                    }
                    .font(cuteFont(17)).frame(maxWidth: .infinity).frame(height: 52)
                    .foregroundStyle(.white).background(Theme.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 26))
                    Button("做成便签贴纸") {
                        if !textDraft.isEmpty {
                            addElement(JournalElement(kind: .note, text: textDraft, y: 0.6,
                                                      fontSize: min(textSize, 20), colorIdx: textColor, fontStyle: textStyle))
                        }
                        showText = false
                    }
                    .font(cuteFont(15)).frame(maxWidth: .infinity).frame(height: 46)
                    .foregroundStyle(Theme.primary).background(Theme.primarySoft)
                    .clipShape(RoundedRectangle(cornerRadius: 23))
                }
                .padding(20)
            }
            .background(Color.white)
            .navigationTitle("添加文字").navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }

    var stickerSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(Array(stickerGroups.enumerated()), id: \.offset) { _, group in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(group.0).font(cuteFont(16)).foregroundStyle(Theme.ink)
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 10) {
                                ForEach(Array(group.1.enumerated()), id: \.offset) { idx, s in
                                    Button {
                                        addElement(JournalElement(kind: .sticker, text: s,
                                                                  x: Double.random(in: 0.25...0.75),
                                                                  y: Double.random(in: 0.25...0.7),
                                                                  rotation: Double.random(in: -12...12),
                                                                  fontSize: 52, colorIdx: idx % 7))
                                        showStickers = false
                                    } label: {
                                        StickerView(kind: s, color: Theme.color(idx % 7), size: 36)
                                            .frame(maxWidth: .infinity).frame(height: 56)
                                            .background(Theme.cream).clipShape(RoundedRectangle(cornerRadius: 16))
                                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
                                    }.buttonStyle(PressableStyle())
                                }
                            }
                        }
                    }
                    Text("胶带").font(cuteFont(16)).foregroundStyle(Theme.ink)
                    HStack(spacing: 10) {
                        ForEach(0..<7, id: \.self) { idx in
                            Button {
                                addElement(JournalElement(kind: .tape, y: 0.15, rotation: -4, colorIdx: idx))
                                showStickers = false
                            } label: {
                                RoundedRectangle(cornerRadius: 8).fill(Theme.palette[idx].opacity(0.55))
                                    .frame(maxWidth: .infinity).frame(height: 30)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Color.white)
            .navigationTitle("贴纸库").navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }

    var paperSheet: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14),
                                    GridItem(.flexible(), spacing: 14)], spacing: 14) {
                    ForEach(PaperKind.allCases) { p in
                        Button { snapshot(); journal.paper = p; showPaper = false } label: {
                            VStack(spacing: 8) {
                                PaperBackground(paper: p)
                                    .aspectRatio(0.75, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .overlay(RoundedRectangle(cornerRadius: 16)
                                        .stroke(journal.paper == p ? Theme.primary : Theme.line, lineWidth: journal.paper == p ? 3 : 1))
                                Text(p.rawValue).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.ink)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Color.white)
            .navigationTitle("背景纸").navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }

    var brushSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 10) {
                    brushModeButton("画笔", "pencil.tip", 1)
                    brushModeButton("荧光笔", "highlighter", 2)
                    brushModeButton("橡皮", "eraser.fill", 3)
                    brushModeButton("关闭", "xmark.circle.fill", 0)
                }
                Text("颜色").font(cuteFont(16)).foregroundStyle(Theme.ink)
                HStack(spacing: 10) {
                    ForEach(Array(Theme.palette.enumerated()), id: \.offset) { idx, c in
                        Button { brushColor = idx; if brushMode == 0 || brushMode == 3 { brushMode = 1 } } label: {
                            Circle().fill(c).frame(width: 36, height: 36)
                                .overlay(Circle().stroke(Theme.ink.opacity(brushColor == idx ? 0.5 : 0), lineWidth: 2.5))
                        }
                    }
                }
                HStack {
                    Text("粗细").font(cuteFont(16)).foregroundStyle(Theme.ink)
                    Slider(value: $brushWidth, in: 1...10, step: 0.5).tint(Theme.primary)
                }
                Button("清空涂鸦") { snapshot(); journal.strokes = [] }
                    .font(cuteFont(15)).foregroundStyle(Theme.primary)
                Spacer()
            }
            .padding(20)
            .background(Color.white)
            .navigationTitle("涂鸦").navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.height(340)])
    }

    func brushModeButton(_ title: String, _ icon: String, _ mode: Int) -> some View {
        Button { brushMode = mode; if mode == 0 { showBrush = false } } label: {
            VStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 22))
                Text(title).font(.system(size: 12, weight: .bold))
            }
            .frame(maxWidth: .infinity).frame(height: 64)
            .foregroundStyle(brushMode == mode ? .white : Theme.ink)
            .background(brushMode == mode ? Theme.primary : Theme.cream)
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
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

    @MainActor func renderExport() -> UIImage? {
        let size = CGSize(width: 750, height: 1000)
        let view = ZStack {
            PaperBackground(paper: journal.paper)
            ForEach(journal.elements.sorted(by: { $0.z < $1.z })) { el in
                ElementContent(el: el).scaleEffect(el.scale * 1.9).rotationEffect(.degrees(el.rotation))
                    .position(x: el.x * size.width, y: el.y * size.height)
            }
            Canvas { ctx, s in
                for stroke in journal.strokes where stroke.points.count > 1 {
                    var path = Path()
                    path.move(to: CGPoint(x: stroke.points[0].x * s.width, y: stroke.points[0].y * s.height))
                    for pt in stroke.points.dropFirst() {
                        path.addLine(to: CGPoint(x: pt.x * s.width, y: pt.y * s.height))
                    }
                    let hl = stroke.highlighter ?? false
                    let color: Color = stroke.eraser ? journal.paper.base
                        : Theme.color(stroke.colorIdx).opacity(hl ? 0.35 : 0.9)
                    let w = stroke.eraser ? 44 : (hl ? max(stroke.width * 8, 28) : stroke.width * 2)
                    ctx.stroke(path, with: .color(color),
                               style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
                }
            }
        }.frame(width: size.width, height: size.height)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        return renderer.uiImage
    }
}
