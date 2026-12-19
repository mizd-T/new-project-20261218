import SwiftUI

// 只读渲染一页（预览用，无工具栏无手势）
struct PageCanvasView: View {
    let page: JournalPage
    let size: CGSize
    var body: some View {
        ZStack {
            PaperBackground(paper: page.paper).zIndex(0)
            Canvas { ctx, s in
                for stroke in page.strokes where !stroke.points.isEmpty {
                    let hl = stroke.highlighter ?? false
                    let w = stroke.eraser ? 22 : (hl ? max(stroke.width * 4, 14) : stroke.width)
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
            }.zIndex(1)
            ForEach(page.elements.sorted(by: { $0.z < $1.z })) { el in
                ElementContent(el: el)
                    .scaleEffect(el.scale)
                    .rotationEffect(.degrees(el.rotation))
                    .position(x: el.x * size.width, y: el.y * size.height)
                    .zIndex(10 + Double(max(0, el.z)))
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.black.opacity(0.08), radius: 14, y: 6)
    }
}

// 封面：颜色 + 图案 + 自绘贴纸 + 标题样式
struct CoverView: View {
    let journal: Journal
    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Theme.softColor(journal.coverIdx ?? 0),
                                    Theme.color(journal.coverIdx).opacity(0.28)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            pattern
            // 书脊
            HStack(spacing: 0) {
                Rectangle().fill(Theme.color(journal.coverIdx).opacity(0.55)).frame(width: 9)
                Rectangle().fill(Color.white.opacity(0.45)).frame(width: 2)
                Spacer()
            }
            // 大贴纸水印
            StickerView(kind: normalizedSticker(journal.coverEmoji ?? "heart"),
                        color: Theme.color(journal.coverIdx).opacity(0.20), size: 92)
                .rotationEffect(.degrees(14))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .offset(x: 18, y: 18)
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    Capsule().fill(Theme.color(journal.coverIdx).opacity(0.8)).frame(width: 36, height: 4)
                    Spacer()
                    StickerView(kind: normalizedSticker(journal.coverEmoji ?? "heart"),
                                color: Theme.color(journal.coverIdx), size: 34)
                        .rotationEffect(.degrees(8))
                        .shadow(color: Theme.color(journal.coverIdx).opacity(0.4), radius: 5, y: 3)
                }
                Text(journal.title)
                    .font(styledFont(20, style: journal.coverTitleStyle ?? 0))
                    .foregroundStyle(Color(red: 0.18, green: 0.16, blue: 0.20))
                    .lineLimit(2)
                    .padding(.horizontal, 10).padding(.vertical, 7)
                    .background(Color.white.opacity(0.72))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                Spacer(minLength: 0)
                HStack(spacing: 5) {
                    Image(systemName: "book.pages.fill").font(.system(size: 11, weight: .semibold))
                    Text("共 \(journal.pages.count) 页").font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 9).padding(.vertical, 4)
                .background(Theme.color(journal.coverIdx).opacity(0.85))
                .clipShape(Capsule())
            }
            .padding(.leading, 22).padding(.trailing, 14).padding(.vertical, 14)
            RoundedRectangle(cornerRadius: 3)
                .fill(Theme.color(journal.coverIdx).opacity(0.45))
                .frame(width: 54, height: 14)
                .rotationEffect(.degrees(-4))
                .offset(x: 24, y: -6)
        }
    }
    @ViewBuilder var pattern: some View {
        Canvas { ctx, size in
            let c = Theme.color(journal.coverIdx).opacity(0.22)
            switch journal.coverPattern ?? 0 {
            case 1:
                var x: CGFloat = 20
                while x < size.width {
                    var y: CGFloat = 20
                    while y < size.height {
                        ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 6, height: 6)), with: .color(c))
                        y += 36
                    }
                    x += 36
                }
            case 2:
                var row = 0; var y: CGFloat = 26
                while y < size.height {
                    var x: CGFloat = row % 2 == 0 ? 24 : 50
                    while x < size.width {
                        ctx.fill(StarShape().path(in: CGRect(x: x - 7, y: y - 7, width: 14, height: 14)), with: .color(c))
                        x += 52
                    }
                    y += 50; row += 1
                }
            case 3:
                var row = 0; var y: CGFloat = 26
                while y < size.height {
                    var x: CGFloat = row % 2 == 0 ? 24 : 50
                    while x < size.width {
                        ctx.fill(HeartShape().path(in: CGRect(x: x - 7, y: y - 7, width: 14, height: 14)), with: .color(c))
                        x += 52
                    }
                    y += 50; row += 1
                }
            case 4:
                var p = Path(); var x: CGFloat = -size.height
                while x < size.width {
                    p.move(to: CGPoint(x: x, y: size.height))
                    p.addLine(to: CGPoint(x: x + size.height, y: 0))
                    x += 26
                }
                ctx.stroke(p, with: .color(c), lineWidth: 5)
            default:
                break
            }
        }
    }
}

let coverPatternNames = ["纯色", "波点", "星星", "爱心", "斜纹"]
let coverStickers = ["flower", "heart", "star", "cloud", "sun", "moon", "cat", "bear", "rainbow", "leaf", "balloon", "sparkle"]

struct CoverEditSheet: View {
    @Binding var journal: Journal
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    CoverView(journal: journal)
                        .aspectRatio(0.82, contentMode: .fit)
                        .frame(maxWidth: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
                        .frame(maxWidth: .infinity)
                    Text("封面颜色").font(cuteFont(16)).foregroundStyle(Theme.ink)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(Array(Theme.palette.enumerated()), id: \.offset) { idx, c in
                                Button { journal.coverIdx = idx } label: {
                                    Circle().fill(c).frame(width: 36, height: 36)
                                        .overlay(Circle().stroke(Theme.ink.opacity((journal.coverIdx ?? 0) == idx ? 0.55 : 0), lineWidth: 2.5))
                                }
                            }
                        }
                    }
                    Text("封面图案").font(cuteFont(16)).foregroundStyle(Theme.ink)
                    ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(coverPatternNames.enumerated()), id: \.offset) { idx, name in
                            Button(name) { journal.coverPattern = idx }
                                .font(.system(size: 13, weight: .bold))
                                .padding(.horizontal, 13).frame(height: 36)
                                .foregroundStyle((journal.coverPattern ?? 0) == idx ? .white : Theme.ink)
                                .background((journal.coverPattern ?? 0) == idx ? Theme.primary : Theme.cream)
                                .clipShape(Capsule())
                        }
                    }
                    }
                    Text("封面贴纸").font(cuteFont(16)).foregroundStyle(Theme.ink)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 0), spacing: 10), count: 6), spacing: 10) {
                        ForEach(coverStickers, id: \.self) { s in
                            Button { journal.coverEmoji = s } label: {
                                StickerView(kind: s, color: Theme.color(journal.coverIdx), size: 34)
                                    .frame(maxWidth: .infinity).frame(height: 54)
                                    .background(Theme.cream).clipShape(RoundedRectangle(cornerRadius: 14))
                                    .overlay(RoundedRectangle(cornerRadius: 14)
                                        .stroke(journal.coverEmoji == s ? Theme.primary : Theme.line,
                                                lineWidth: journal.coverEmoji == s ? 2.5 : 1))
                            }
                        }
                    }
                    Text("标题字体").font(cuteFont(16)).foregroundStyle(Theme.ink)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Array(fontStyleNames.enumerated()), id: \.offset) { idx, name in
                                Button(name) { journal.coverTitleStyle = idx }
                                    .font(styledFont(15, style: idx))
                                    .padding(.horizontal, 14).frame(height: 38)
                                    .foregroundStyle((journal.coverTitleStyle ?? 0) == idx ? .white : Theme.ink)
                                    .background((journal.coverTitleStyle ?? 0) == idx ? Theme.primary : Theme.cream)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                    Button("完成") { dismiss() }
                        .font(cuteFont(17)).frame(maxWidth: .infinity).frame(height: 52)
                        .foregroundStyle(.white).background(Theme.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 26))
                }
                .padding(20)
            }
            .background(Theme.card)
            .navigationTitle("自定义封面").navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.large])
    }
}

// 打开一本先预览翻看，点编辑才进编辑
struct JournalPreviewView: View {
    @EnvironmentObject var store: Store
    @Binding var journal: Journal
    @State private var pageIndex = 0
    @State private var showCoverEdit = false
    @State private var showPages = false
    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $pageIndex) {
                ForEach(Array(journal.pages.enumerated()), id: \.element.id) { idx, pg in
                    GeometryReader { geo in
                        let w: CGFloat = min(geo.size.width - 32, (geo.size.height - 16) * 0.75)
                        PageCanvasView(page: pg, size: CGSize(width: w, height: w / 0.75))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .tag(idx)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.spring(response: 0.5, dampingFraction: 0.85), value: pageIndex)
            bottomBar
        }
        .background(AppBackground())
        .toolbar(.hidden, for: .tabBar)
        .onAppear { store.tabBarHideCount += 1 }
        .onDisappear { store.tabBarHideCount = max(0, store.tabBarHideCount - 1) }
        .toolbarBackground(Theme.cream, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .navigationTitle(journal.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button { showCoverEdit = true } label: { Label("自定义封面", systemImage: "paintpalette.fill") }
                } label: { Image(systemName: "ellipsis.circle") }
            }
        }
        .sheet(isPresented: $showCoverEdit) { CoverEditSheet(journal: $journal) }
        .onChange(of: journal.pages.count) { _, count in
            pageIndex = min(pageIndex, max(0, count - 1))
        }
    }
    var bottomBar: some View {
        HStack(spacing: 10) {
            Button { if pageIndex > 0 { withAnimation { pageIndex -= 1 } } } label: {
                Image(systemName: "chevron.left").font(.system(size: 14, weight: .bold))
                    .frame(width: 38, height: 38).background(Theme.card).clipShape(Circle())
                    .overlay(Circle().stroke(Theme.line, lineWidth: 1))
            }.disabled(pageIndex == 0)
            Button { showPages = true } label: {
                Text("第 \(pageIndex + 1) / \(journal.pages.count) 页")
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.sub)
                    .padding(.horizontal, 12).frame(height: 38)
                    .background(Theme.card).clipShape(Capsule())
                    .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
            }
            Button { if pageIndex < journal.pages.count - 1 { withAnimation { pageIndex += 1 } } } label: {
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold))
                    .frame(width: 38, height: 38).background(Theme.card).clipShape(Circle())
                    .overlay(Circle().stroke(Theme.line, lineWidth: 1))
            }.disabled(pageIndex >= journal.pages.count - 1)
            Spacer()
            NavigationLink {
                EditorView(journal: $journal, initialPage: pageIndex)
            } label: {
                Label("编辑这一页", systemImage: "pencil")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .padding(.horizontal, 18).frame(height: 44)
                    .foregroundStyle(.white).background(Theme.primary)
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .foregroundStyle(Theme.ink)
        .sheet(isPresented: $showPages) { pagesSheet }
    }
    var pagesSheet: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 4), spacing: 16) {
                    ForEach(Array(journal.pages.enumerated()), id: \.element.id) { idx, pg in
                        Button { withAnimation { pageIndex = idx }; showPages = false } label: {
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
                    Button {
                        var pg = JournalPage()
                        pg.paper = journal.pages[pageIndex].paper
                        journal.pages.append(pg)
                        withAnimation { pageIndex = journal.pages.count - 1 }
                        showPages = false
                    } label: {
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
            }
            .background(Theme.cream)
            .navigationTitle("全部页面").navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
    }
}
