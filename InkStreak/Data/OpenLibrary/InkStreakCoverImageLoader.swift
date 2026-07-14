import UIKit

enum InkStreakCoverImageLoader {
    static let minimumBytes = 3_000
    static let minimumDimension: CGFloat = 20

    static func firstValid(from urls: [URL]) async -> UIImage? {
        for url in urls {
            if let image = await load(from: url) { return image }
        }
        return nil
    }

    static func load(from url: URL) async -> UIImage? {
        guard let (data, response) = try? await URLSession.shared.data(from: url),
              let http = response as? HTTPURLResponse,
              http.statusCode == 200,
              data.count > minimumBytes,
              let image = UIImage(data: data),
              image.size.width > minimumDimension,
              image.size.height > minimumDimension else { return nil }
        return image
    }
}
