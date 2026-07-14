import SwiftUI
import WebKit

struct InkStreakOpenLibraryWebView: View {
    let url: URL
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            InkStreakOpenLibraryWebViewRepresentable(url: url)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle("Open Library")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }
                    }
                }
        }
    }
}

struct InkStreakOpenLibraryWebViewRepresentable: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct InkStreakViewAtSourceButton: View {
    let url: URL
    var title: String = "Open Library source"
    @State private var showWebView = false

    var body: some View {
        Button {
            showWebView = true
        } label: {
            Label(title, systemImage: "safari")
        }
        .sheet(isPresented: $showWebView) {
            InkStreakOpenLibraryWebView(url: url)
        }
    }
}
