import SwiftUI

struct InkStreakBookRecommendationsView: View {
    private let cardWidth: CGFloat = 110
    private let coverWidth: CGFloat = 90
    private let coverHeight: CGFloat = 130
    private let cardHeight: CGFloat = 200

    var onBookAdded: () -> Void = {}
    @State private var feed: InkStreakRecommendationFeed?
    @State private var addingID: String?
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if let feed {
                if !feed.curated.isEmpty { section(InkStreakMetadata.curatedTitle, "Based on your library", feed.curated) }
                if !feed.discover.isEmpty { section(InkStreakMetadata.discoverTitle, "From Open Library", feed.discover) }
            } else {
                HStack {
                    ProgressView().tint(InkTheme.terracotta)
                    Text("Finding volumes…").font(InkTheme.serifBody).foregroundStyle(InkTheme.inkLight)
                }.frame(maxWidth: .infinity).padding().background(InkTheme.mist.opacity(0.3)).clipShape(RoundedRectangle(cornerRadius: 4))
            }
        }
        .task { feed = await InkStreakFactory.shared.makeFetchRecommendationsUseCase().execute() }
        .alert("Could not add book", isPresented: .init(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK") { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }

    private func section(_ title: String, _ subtitle: String, _ items: [InkStreakBookRecommendation]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(InkTheme.serifHeadline).foregroundStyle(InkTheme.ink)
            Text(subtitle).font(InkTheme.serifBody).foregroundStyle(InkTheme.inkLight)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) { ForEach(items) { card($0) } }
            }
        }.padding().background(InkTheme.mist.opacity(0.3)).clipShape(RoundedRectangle(cornerRadius: 4))
    }

    private func card(_ item: InkStreakBookRecommendation) -> some View {
        Button { Task { await add(item) } } label: {
            VStack(alignment: .leading, spacing: 6) {
                InkStreakOpenLibraryCoverImage(
                    urls: item.coverURLs,
                    width: coverWidth,
                    height: coverHeight,
                    cornerRadius: 2,
                    placeholderFill: InkTheme.mist,
                    placeholderIconColor: InkTheme.inkLight
                )
                Text(item.title).font(InkTheme.serifBody).foregroundStyle(InkTheme.ink).lineLimit(2)
                    .frame(width: cardWidth, height: 34, alignment: .topLeading)
                Text(item.author).font(.caption).foregroundStyle(InkTheme.terracotta).lineLimit(1)
                    .frame(width: cardWidth, height: 14, alignment: .topLeading)
                Text("Add to flow").font(.caption2).foregroundStyle(InkTheme.inkLight)
                    .frame(width: cardWidth, height: 14, alignment: .topLeading)
            }
            .frame(width: cardWidth, height: cardHeight, alignment: .topLeading)
        }
        .buttonStyle(.plain)
        .disabled(addingID != nil)
    }

    private func add(_ item: InkStreakBookRecommendation) async {
        guard item.isbn != nil || !item.isbnCandidates.isEmpty else { return }
        addingID = item.id; defer { addingID = nil }
        do {
            _ = try await InkStreakFactory.shared.makeAddBookUseCase().execute(recommendation: item)
            feed = await InkStreakFactory.shared.makeFetchRecommendationsUseCase().execute()
            onBookAdded()
        } catch { errorMessage = "Could not fetch book from Open Library" }
    }
}
