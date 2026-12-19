import SwiftUI
import PhotosUI

struct PaperBackground: View {
    let paper: PaperKind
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
