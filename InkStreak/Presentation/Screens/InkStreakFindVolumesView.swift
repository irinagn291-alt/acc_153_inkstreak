import SwiftUI

struct InkStreakFindVolumesView: View {
    var onBookAdded: () -> Void = {}
    var onScan: () -> Void = {}
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var searchResults: [InkStreakBookRecommendation] = []
    @State private var feed: InkStreakRecommendationFeed?
    @State private var isSearching = false
    @State private var addingID: String?
    @State private var errorMessage: String?
    @State private var searchTask: Task<Void, Never>?
    @FocusState private var searchFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    searchField
                    if isSearching {
                        HStack(spacing: 10) {
                            ProgressView().tint(InkTheme.terracotta)
                            Text("Searching the inkwell…")
                                .font(.system(size: 14, design: .serif))
                                .foregroundStyle(InkTheme.inkLight)
                        }
                    } else if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        resultsSection("Search", searchResults)
                    }
                    if let feed {
                        if !feed.curated.isEmpty {
                            resultsSection(InkStreakMetadata.curatedTitle, feed.curated)
                        }
                        if !feed.discover.isEmpty {
                            resultsSection(InkStreakMetadata.discoverTitle, feed.discover)
                        }
                    } else if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        HStack(spacing: 10) {
                            ProgressView().tint(InkTheme.terracotta)
                            Text("Loading companions…")
                                .font(.system(size: 14, design: .serif))
                                .foregroundStyle(InkTheme.inkLight)
                        }
                    }
                    Text("Choosing a volume archives the one currently on the desk.")
                        .font(.system(size: 13, design: .serif))
                        .foregroundStyle(InkTheme.inkLight)
                }
                .padding(20)
            }
            .inkScreenStyle()
            .navigationTitle("Find volumes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .font(.system(size: 16, design: .serif))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            onScan()
                        }
                    } label: {
                        Image(systemName: "barcode.viewfinder")
                    }
                    .accessibilityLabel("Scan ISBN")
                }
            }
            .task {
                feed = await InkStreakFactory.shared.makeFetchRecommendationsUseCase().execute()
            }
            .alert("Could not add book", isPresented: .init(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
        .preferredColorScheme(.light)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(InkTheme.inkLight)
            TextField("Title, author, or ISBN", text: $query)
                .font(.system(size: 17, design: .serif))
                .foregroundStyle(InkTheme.ink)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($searchFocused)
                .submitLabel(.search)
                .onSubmit { Task { await runSearch() } }
                .onChange(of: query) { _, newValue in
                    searchTask?.cancel()
                    let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard trimmed.count >= 2 else {
                        searchResults = []
                        isSearching = false
                        return
                    }
                    searchTask = Task {
                        try? await Task.sleep(nanoseconds: 350_000_000)
                        guard !Task.isCancelled else { return }
                        await runSearch()
                    }
                }
            if !query.isEmpty {
                Button {
                    query = ""
                    searchResults = []
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(InkTheme.inkLight)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(InkTheme.mist.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func resultsSection(_ title: String, _ items: [InkStreakBookRecommendation]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.system(size: 20, weight: .semibold, design: .serif))
                .foregroundStyle(InkTheme.ink)
            if items.isEmpty {
                Text("Nothing matched.")
                    .font(.system(size: 14, design: .serif))
                    .foregroundStyle(InkTheme.inkLight)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(items) { item in
                        volumeRow(item)
                    }
                }
            }
        }
    }

    private func volumeRow(_ item: InkStreakBookRecommendation) -> some View {
        HStack(spacing: 14) {
            InkStreakOpenLibraryCoverImage(
                urls: item.coverURLs,
                width: 52,
                height: 78,
                cornerRadius: 4,
                placeholderFill: InkTheme.mist,
                placeholderIconColor: InkTheme.inkLight
            )
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .foregroundStyle(InkTheme.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(item.author)
                    .font(.system(size: 13, design: .serif))
                    .foregroundStyle(InkTheme.terracotta)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    if let year = item.publishYear {
                        Text("\(year)")
                    }
                    if !item.subject.isEmpty, item.subject != "search" {
                        Text("· \(item.subject)")
                    }
                }
                .font(.system(size: 12, design: .serif))
                .foregroundStyle(InkTheme.inkLight)
                .lineLimit(1)
                InkStreakViewAtSourceButton(url: item.sourceURL, title: "Source")
                    .font(.system(size: 12, design: .serif))
                    .foregroundStyle(InkTheme.inkLight)
            }
            Spacer(minLength: 0)
            if addingID == item.id {
                ProgressView().tint(InkTheme.terracotta)
            } else {
                Button {
                    Task { await add(item) }
                } label: {
                    Text("Place")
                        .font(.system(size: 13, weight: .semibold, design: .serif))
                        .foregroundStyle(InkTheme.paper)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(InkTheme.ink)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(addingID != nil)
            }
        }
        .padding(12)
        .background(InkTheme.paper)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(InkTheme.mist, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func runSearch() async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            searchResults = []
            return
        }
        isSearching = true
        defer { isSearching = false }
        searchResults = (try? await InkStreakFactory.shared.makeOpenLibrary().searchBooks(query: trimmed, limit: 20)) ?? []
    }

    private func add(_ item: InkStreakBookRecommendation) async {
        guard item.isbn != nil || !item.isbnCandidates.isEmpty else {
            errorMessage = "No ISBN for this volume"
            return
        }
        addingID = item.id
        defer { addingID = nil }
        do {
            _ = try await InkStreakFactory.shared.makeAddBookUseCase().execute(recommendation: item)
            onBookAdded()
            dismiss()
        } catch {
            errorMessage = "Could not fetch book from Open Library"
        }
    }
}
