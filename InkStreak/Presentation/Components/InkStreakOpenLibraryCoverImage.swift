import SwiftUI

struct InkStreakOpenLibraryCoverImage: View {
    let urls: [URL]
    var width: CGFloat = 90
    var height: CGFloat = 130
    var cornerRadius: CGFloat = 6
    var placeholderFill: Color = .gray.opacity(0.25)
    var placeholderIconColor: Color = .secondary

    @State private var image: UIImage?
    @State private var finished = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(placeholderFill)
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if !finished {
                ProgressView()
            } else {
                Image(systemName: "book.closed")
                    .font(.title2)
                    .foregroundStyle(placeholderIconColor)
            }
        }
        .frame(width: width, height: height)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        .task(id: urls.map(\.absoluteString).joined()) {
            await load()
        }
    }

    private func load() async {
        image = nil
        finished = false
        if let loaded = await InkStreakCoverImageLoader.firstValid(from: urls) {
            image = loaded
        }
        finished = true
    }
}

struct InkStreakBookCoverImage: View {
    let book: InkStreakBook
    var width: CGFloat = 90
    var height: CGFloat = 130
    var cornerRadius: CGFloat = 6
    var placeholderFill: Color = .gray.opacity(0.25)
    var placeholderIconColor: Color = .secondary

    var body: some View {
        InkStreakOpenLibraryCoverImage(
            urls: book.coverCandidateURLs,
            width: width,
            height: height,
            cornerRadius: cornerRadius,
            placeholderFill: placeholderFill,
            placeholderIconColor: placeholderIconColor
        )
    }
}
