import SwiftUI

struct InkStreakCoverPuzzleView: View {
    let book: InkStreakBook
    @Environment(\.dismiss) private var dismiss

    @State private var engine = InkStreakSlidingPuzzleEngine()
    @State private var cover: UIImage?
    @State private var moves = 0
    @State private var solved = false
    @State private var loading = true

    private let gridSize = 3
    private let tileSpacing: CGFloat = 4

    var body: some View {
        ZStack {
            InkTheme.paper.ignoresSafeArea()
            VStack(spacing: 20) {
                header
                    .zIndex(2)
                puzzleBoard
                    .zIndex(1)
                footer
                    .zIndex(2)
            }
            .padding()
            if solved { winOverlay.zIndex(3) }
        }
        .task(id: book.id) { await loadCover() }
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .foregroundStyle(InkTheme.ink)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Spacer()
            VStack(spacing: 2) {
                Text(InkStreakArcadeGame.coverPuzzle.title)
                    .font(InkTheme.serifHeadline)
                    .foregroundStyle(InkTheme.ink)
                Text(book.title)
                    .font(.caption)
                    .foregroundStyle(InkTheme.inkLight)
                    .lineLimit(1)
            }
            Spacer()
            Text("\(moves)")
                .font(InkTheme.serifHeadline)
                .foregroundStyle(InkTheme.terracotta)
                .frame(minWidth: 44, alignment: .trailing)
        }
    }

    private var puzzleBoard: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let tileSize = (side - tileSpacing * CGFloat(gridSize - 1)) / CGFloat(gridSize)
            let columns = Array(repeating: GridItem(.fixed(tileSize), spacing: tileSpacing), count: gridSize)

            LazyVGrid(columns: columns, spacing: tileSpacing) {
                ForEach(0..<engine.gridCount, id: \.self) { index in
                    tileView(at: index, size: tileSize)
                }
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .contentShape(Rectangle())
        }
        .aspectRatio(1, contentMode: .fit)
        .padding(.horizontal, 8)
    }

    @ViewBuilder
    private func tileView(at index: Int, size: CGFloat) -> some View {
        let tile = engine.tile(at: index)
        let isBlank = tile == engine.blankTile
        let source = engine.sourceRowCol(for: tile)

        Button { handleTap(at: index) } label: {
            Group {
                if isBlank {
                    blankTile
                } else if let cover {
                    PuzzleTileImage(image: cover, row: source.row, col: source.col, gridSize: gridSize)
                        .allowsHitTesting(false)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(InkTheme.paper, lineWidth: 1))
                } else {
                    numberedTile(tile)
                }
            }
            .frame(width: size, height: size)
            .contentShape(Rectangle())
            .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .buttonStyle(.plain)
        .disabled(isBlank || solved)
        .opacity(isBlank ? 0.55 : 1)
    }

    private var blankTile: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(InkTheme.mist.opacity(0.35))
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .strokeBorder(InkTheme.terracotta.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            )
    }

    private func numberedTile(_ tile: Int) -> some View {
        let tone = 0.25 + Double(tile) / Double(engine.gridCount) * 0.35
        return ZStack {
            RoundedRectangle(cornerRadius: 4).fill(InkTheme.terracotta.opacity(tone))
            Text("\(tile + 1)")
                .font(InkTheme.serifHeadline)
                .foregroundStyle(InkTheme.ink)
        }
    }

    private var footer: some View {
        VStack(spacing: 8) {
            Text("Slide fragments to restore the cover")
                .font(InkTheme.serifBody)
                .foregroundStyle(InkTheme.inkLight)
            if loading {
                ProgressView().tint(InkTheme.terracotta)
            }
            Button("Shuffle", action: reshuffle)
                .font(InkTheme.serifBody)
                .foregroundStyle(InkTheme.terracotta)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .contentShape(Rectangle())
                .disabled(solved)
        }
    }

    private var winOverlay: some View {
        VStack(spacing: 16) {
            Image(systemName: "books.vertical.fill")
                .font(.largeTitle)
                .foregroundStyle(InkTheme.terracotta)
            Text("Cover Restored")
                .font(InkTheme.serifTitle)
                .foregroundStyle(InkTheme.ink)
            Text("+\(rewardPages) pages logged")
                .font(InkTheme.serifBody)
                .foregroundStyle(InkTheme.inkLight)
            Button("Done", action: finish)
                .font(InkTheme.serifHeadline)
                .foregroundStyle(InkTheme.paper)
                .padding(.horizontal, 28)
                .padding(.vertical, 10)
                .background(InkTheme.terracotta)
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .padding(28)
        .background(InkTheme.paper.opacity(0.96))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .shadow(color: InkTheme.ink.opacity(0.15), radius: 12, y: 6)
        .transition(.scale.combined(with: .opacity))
    }

    private var rewardPages: Int { max(3, 12 - moves / 4) }

    private func handleTap(at index: Int) {
        guard !solved else { return }
        var next = engine
        guard next.move(index) else { return }
        engine = next
        moves += 1
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        guard engine.isSolved else { return }
        withAnimation { solved = true }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func reshuffle() {
        engine = InkStreakSlidingPuzzleEngine()
        moves = 0
        solved = false
    }

    private func finish() {
        Task {
            try? await InkStreakFactory.shared.makeLogPagesUseCase().execute(bookId: book.id, pages: rewardPages)
            dismiss()
        }
    }

    private func loadCover() async {
        loading = true
        cover = await InkStreakCoverImageLoader.firstValid(from: book.coverCandidateURLs) ?? PuzzleArtwork.make(for: book)
        loading = false
    }
}

private struct PuzzleTileImage: View {
    let image: UIImage
    let row: Int
    let col: Int
    let gridSize: Int

    var body: some View {
        GeometryReader { geo in
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(
                    width: geo.size.width * CGFloat(gridSize),
                    height: geo.size.height * CGFloat(gridSize)
                )
                .offset(
                    x: -geo.size.width * CGFloat(col),
                    y: -geo.size.height * CGFloat(row)
                )
                .allowsHitTesting(false)
        }
        .clipped()
        .compositingGroup()
        .allowsHitTesting(false)
    }
}

private enum PuzzleArtwork {
    static func make(for book: InkStreakBook) -> UIImage {
        let size = CGSize(width: 300, height: 450)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let layers: [(UIColor, CGRect)] = [
                (UIColor(red: 0.96, green: 0.94, blue: 0.90, alpha: 1), CGRect(origin: .zero, size: size)),
                (UIColor(red: 0.76, green: 0.42, blue: 0.28, alpha: 0.35), CGRect(x: 20, y: 30, width: size.width - 40, height: size.height - 60)),
                (UIColor(red: 0.15, green: 0.12, blue: 0.10, alpha: 0.12), CGRect(x: 36, y: 80, width: size.width - 72, height: size.height - 160))
            ]
            layers.forEach { color, rect in
                color.setFill()
                context.fill(rect)
            }

            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 22, weight: .semibold),
                .foregroundColor: UIColor(red: 0.15, green: 0.12, blue: 0.10, alpha: 1)
            ]
            let authorAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 14, weight: .regular),
                .foregroundColor: UIColor(red: 0.35, green: 0.30, blue: 0.27, alpha: 1)
            ]
            (book.title as NSString).draw(
                in: CGRect(x: 40, y: 120, width: size.width - 80, height: 120),
                withAttributes: titleAttrs
            )
            (book.author as NSString).draw(
                in: CGRect(x: 40, y: 250, width: size.width - 80, height: 40),
                withAttributes: authorAttrs
            )
        }
    }
}

#Preview {
    InkStreakCoverPuzzleView(book: InkStreakBook(
        id: UUID(),
        isbn: "9780340951439",
        title: "Misery",
        author: "Stephen King",
        coverURL: nil,
        genre: "Horror",
        totalPages: 400,
        currentPage: 0,
        dateAdded: .now,
        isActive: true,
        flavorMeta: "Autumn '24", archivedAt: nil
    ))
}
