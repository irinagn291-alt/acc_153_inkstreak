import SwiftUI

enum InkTheme {
    static let paper = Color(red: 0.97, green: 0.95, blue: 0.91)
    static let paperDeep = Color(red: 0.93, green: 0.90, blue: 0.84)
    static let ink = Color(red: 0.12, green: 0.10, blue: 0.09)
    static let terracotta = Color(red: 0.72, green: 0.38, blue: 0.24)
    static let mist = Color(red: 0.88, green: 0.85, blue: 0.80)
    static let inkLight = Color(red: 0.42, green: 0.36, blue: 0.32)
    static let wash = Color(red: 0.94, green: 0.88, blue: 0.82)

    static let serifTitle = Font.system(.title, design: .serif).weight(.medium)
    static let serifHeadline = Font.system(.headline, design: .serif)
    static let serifBody = Font.system(.body, design: .serif)

    @ViewBuilder
    static var screenBackground: some View {
        ZStack {
            paper.ignoresSafeArea()
            LinearGradient(
                colors: [wash.opacity(0.55), paper, paperDeep.opacity(0.65)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        }
    }
}

struct InkBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        ZStack {
            InkTheme.screenBackground
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .background(InkTheme.paper)
        .preferredColorScheme(.light)
    }
}

extension View {
    func inkBackground() -> some View {
        modifier(InkBackgroundModifier())
    }

    func inkScreenStyle() -> some View {
        self
            .scrollContentBackground(.hidden)
            .toolbarBackground(InkTheme.paper, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
            .preferredColorScheme(.light)
            .inkBackground()
    }
}
