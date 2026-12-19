import SwiftUI
import PhotosUI

struct PaperBackground: View {
    let paper: PaperKind
    var body: some View {
        ZStack {
            (paper == .kraft ? Theme.kraft.opacity(0.55) : Theme.paper)
            Canvas { ctx, size in
                if paper == .lined || paper == .grid {
                    var p = Path()
                    var y: CGFloat = 44
                    while y < size.height { p.move(to: CGPoint(x: 18, y: y)); p.addLine(to: CGPoint(x: size.width - 18, y: y)); y += 30 }
                    if paper == .grid {
                        var x: CGFloat = 36
                        while x < size.width { p.move(to: CGPoint(x: x, y: 16)); p.addLine(to: CGPoint(x: x, y: size.height - 16)); x += 30 }
                    }
                    ctx.stroke(p, with: .color(Theme.ink.opacity(0.10)), lineWidth: 0.7)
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
            Text(el.text).font(el.serif ? serifFont(el.fontSize) : .system(size: el.fontSize))
                .foregroundStyle(Theme.ink).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 260)
        case .image:
            if let data = el.imageData, let img = UIImage(data: data) {
                Image(uiImage: img).resizable().scaledToFill().frame(width: 170, height: 170)
                    .saturation(0.55).clipped()
                    .overlay(Rectangle().stroke(Theme.ink.opacity(0.35), lineWidth: 1))
                    .padding(6).background(Color.white.opacity(0.7))
            } else { Image(systemName: "photo").foregroundStyle(Theme.sage) }
        case .tape:
            RoundedRectangle(cornerRadius: 2).fill(Theme.kraft.opacity(0.75)).frame(width: 120, height: 26)
                .overlay(HStack(spacing: 8) { ForEach(0..<6, id: \.self) { _ in Circle().fill(Theme.paper.opacity(0.5)).frame(width: 4, height: 4) } })
        case .note:
            Text(el.text).font(serifFont(el.fontSize)).foregroundStyle(Theme.ink)
                .padding(12).background(Theme.kraft.opacity(0.35))
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(Theme.line, lineWidth: 1))
        case .stamp:
            Text(el.text).font(serifFont(15, weight: .semibold)).foregroundStyle(Theme.sage.opacity(0.85))
                .padding(.horizontal, 10).padding(.vertical, 6)
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(Theme.sage.opacity(0.7), lineWidth: 1.2))
        case .sketch:
            Image(systemName: "pencil.line").foregroundStyle(Theme.ink)
        }
    }
}

struct DraggableElement: View {
    @Binding var el: JournalElement
    let canvas: CGSize
    let selected: Bool
    let onSelect: () -> Void
    @State private var drag = CGSize.zero
    @State private var mag: CGFloat = 1
    @State private var rot: Angle = .zero
    var body: some View {
        ElementContent(el: el)
            .scaleEffect(el.scale * mag)
            .rotationEffect(.degrees(el.rotation) + rot)
            .padding(8)
            .overlay(selected ? RoundedRectangle(cornerRadius: 4).stroke(Theme.sage, style: StrokeStyle(lineWidth: 1, dash: [4, 3])) : nil)
            .position(x: el.x * canvas.width + drag.width, y: el.y * canvas.height + drag.height)
            .onTapGesture { onSelect() }
            .gesture(
                DragGesture(minimumDistance: 2)
                    .onChanged { v in onSelect(); drag = v.translation }
                    .onEnded { v in
                        el.x = min(0.95, max(0.05, el.x + v.translation.width / canvas.width))
                        el.y = min(0.96, max(0.04, el.y + v.translation.height / canvas.height))
                        drag = .zero
                    }
                    .simultaneously(with: MagnificationGesture()
                        .onChanged { mag = $0 }
                        .onEnded { el.scale = min(3, max(0.3, el.scale * $0)); mag = 1 })
                    .simultaneously(with: RotationGesture()
                        .onChanged { rot = $0 }
                        .onEnded { el.rotation += $0.degrees; rot = .zero })
            )
    }
}

struct EditorView: View {
    @Binding var journal: Journal
    @State private var selected: UUID?
    @State private var drawing = false
    @State private var erasing = false
    @State private var currentStroke: [CGPoint] = []
    @State private var showText = false
    @State private var newText = ""
    @State private var showStickers = false
    @State private var showPaper = false
    @State private var photoItem: PhotosPickerItem?
    @State private var undoStack: [Journal] = []
    @State private var redoStack: [Journal] = []
    @State private var editingText = ""
    @State private var showEditText = false
    @State private var exportImage: UIImage?
    @State private var showExport = false

    func snapshot() { undoStack.append(journal); if undoStack.count > 40 { undoStack.removeFirst() }; redoStack = [] }
    func addElement(_ el: JournalElement) {
        snapshot(); var e = el; e.z = (journal.elements.map(\.z).max() ?? 0) + 1
        journal.elements.append(e); selected = e.id
    }
    var selectedIndex: Int? { journal.elements.firstIndex(where: { $0.id == selected }) }

    var pageLabel: some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
                Text("— \(journal.page) —").font(serifFont(11)).foregroundStyle(Theme.ink.opacity(0.45))
                Spacer()
            }
            .padding(.bottom, 8)
        }
    }

    @ViewBuilder
    func strokesCanvas(size: CGSize) -> some View {
        Canvas { ctx, s in
            let all: [Stroke] = journal.strokes + (currentStroke.isEmpty ? [] : [Stroke(points: currentStroke, eraser: erasing)])
            for stroke in all {
                guard stroke.points.count > 1 else { continue }
                var path = Path()
                path.move(to: CGPoint(x: stroke.points[0].x * s.width, y: stroke.points[0].y * s.height))
                for pt in stroke.points.dropFirst() {
                    path.addLine(to: CGPoint(x: pt.x * s.width, y: pt.y * s.height))
                }
                let color: Color = stroke.eraser ? Theme.paper : Theme.ink.opacity(0.8)
                let style = StrokeStyle(lineWidth: stroke.eraser ? 18 : stroke.width, lineCap: .round, lineJoin: .round)
                ctx.stroke(path, with: .color(color), style: style)
            }
        }
        .allowsHitTesting(drawing)
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { v in currentStroke.append(CGPoint(x: v.location.x / size.width, y: v.location.y / size.height)) }
            .onEnded { _ in
                if currentStroke.count > 1 { snapshot(); journal.strokes.append(Stroke(points: currentStroke, eraser: erasing)) }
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
            pageLabel
        }
        .frame(width: size.width, height: size.height)
        .overlay(Rectangle().stroke(Theme.line, lineWidth: 1))
        .shadow(color: Theme.ink.opacity(0.06), radius: 4, y: 2)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onTapGesture { if !drawing { selected = nil } }
    }

    @ViewBuilder
    var selectionBar: some View {
        if let i = selectedIndex {
            HStack(spacing: 18) {
                if journal.elements[i].kind == .text || journal.elements[i].kind == .note || journal.elements[i].kind == .stamp {
                    Button { editingText = journal.elements[i].text; showEditText = true } label: { Label("改字", systemImage: "pencil") }
                }
                Button { snapshot(); journal.elements[i].z += 10 } label: { Label("上移", systemImage: "arrow.up") }
                Button { snapshot(); journal.elements[i].z -= 10 } label: { Label("下移", systemImage: "arrow.down") }
                Button(role: .destructive) { snapshot(); journal.elements.remove(at: i); selected = nil } label: { Label("删除", systemImage: "trash") }
            }
            .font(.system(size: 13)).foregroundStyle(Theme.ink)
            .padding(.vertical, 8)
        }
    }

    var toolBar: some View {
        HStack(spacing: 0) {
            tool("文字", "textformat") { newText = ""; showText = true }
            PhotosPicker(selection: $photoItem, matching: .images) {
                VStack(spacing: 3) { Image(systemName: "photo"); Text("图片").font(.system(size: 11)) }
                    .frame(maxWidth: .infinity).foregroundStyle(Theme.ink)
            }
            tool("贴纸", "seal") { showStickers = true }
            tool(drawing ? (erasing ? "橡皮" : "画笔中") : "画笔", drawing ? "pencil.tip.crop.circle.fill" : "pencil.tip") {
                if !drawing { drawing = true; erasing = false }
                else if !erasing { erasing = true }
                else { drawing = false; erasing = false }
            }
            tool("背景", "doc") { showPaper = true }
        }
        .padding(.vertical, 10)
    }

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geo in
                let w: CGFloat = min(geo.size.width - 28, (geo.size.height - 16) * 0.707)
                canvasView(size: CGSize(width: w, height: w / 0.707))
            }
            selectionBar
            Divider().overlay(Theme.line)
            toolBar
        }
        .background(Theme.paper.ignoresSafeArea())
        .navigationTitle(journal.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { if let last = undoStack.popLast() { redoStack.append(journal); journal = last } } label: { Image(systemName: "arrow.uturn.backward") }
                    .disabled(undoStack.isEmpty)
                Button { if let next = redoStack.popLast() { undoStack.append(journal); journal = next } } label: { Image(systemName: "arrow.uturn.forward") }
                    .disabled(redoStack.isEmpty)
                Button { exportImage = renderExport(); showExport = exportImage != nil } label: { Image(systemName: "square.and.arrow.up") }
                    .accessibilityLabel("导出")
            }
        }
        .tint(Theme.ink)
        .alert("添加文字", isPresented: $showText) {
            TextField("写点什么", text: $newText)
            Button("取消", role: .cancel) {}
            Button("贴上") { if !newText.isEmpty { addElement(JournalElement(kind: .text, text: newText, y: 0.4, fontSize: 20)) } }
        }
        .alert("修改文字", isPresented: $showEditText) {
            TextField("文字", text: $editingText)
            Button("取消", role: .cancel) {}
            Button("保存") { if let i = selectedIndex { snapshot(); journal.elements[i].text = editingText } }
        }
        .confirmationDialog("贴纸（克制使用）", isPresented: $showStickers) {
            Button("窄胶带") { addElement(JournalElement(kind: .tape, y: 0.15, rotation: -3)) }
            Button("便签") { addElement(JournalElement(kind: .note, text: "记一笔", y: 0.6, fontSize: 15)) }
            Button("印章 · 已阅") { addElement(JournalElement(kind: .stamp, text: "已阅", x: 0.75, y: 0.75, rotation: -8)) }
            Button("印章 · 存档") { addElement(JournalElement(kind: .stamp, text: "存档", x: 0.75, y: 0.75, rotation: 5)) }
            Button("取消", role: .cancel) {}
        }
        .confirmationDialog("背景纸", isPresented: $showPaper) {
            ForEach(PaperKind.allCases) { p in
                Button(p.rawValue) { snapshot(); journal.paper = p }
            }
            Button("取消", role: .cancel) {}
        }
        .sheet(isPresented: $showExport) {
            if let img = exportImage {
                VStack(spacing: 16) {
                    Image(uiImage: img).resizable().scaledToFit()
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.line, lineWidth: 1))
                    ShareLink(item: Image(uiImage: img), preview: SharePreview(journal.title, image: Image(uiImage: img))) {
                        Text("分享图片").frame(maxWidth: .infinity).frame(height: 44)
                            .foregroundStyle(Theme.paper).background(Theme.ink)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                }.padding(16).background(Theme.paper)
            }
        }
        .onChange(of: photoItem) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self) {
                    addElement(JournalElement(kind: .image, y: 0.45, imageData: data))
                }
            }
        }
    }
    @MainActor func renderExport() -> UIImage? {
        let size = CGSize(width: 595, height: 842)
        let view = ZStack {
            PaperBackground(paper: journal.paper)
            ForEach(journal.elements.sorted(by: { $0.z < $1.z })) { el in
                ElementContent(el: el).scaleEffect(el.scale * 1.6).rotationEffect(.degrees(el.rotation))
                    .position(x: el.x * size.width, y: el.y * size.height)
            }
        }.frame(width: size.width, height: size.height)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        return renderer.uiImage
    }
    func tool(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) { Image(systemName: icon); Text(title).font(.system(size: 11)) }
                .frame(maxWidth: .infinity).foregroundStyle(Theme.ink)
        }
    }
}
