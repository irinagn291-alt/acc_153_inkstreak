import SwiftUI

struct InkStreakSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Desk settings")
                        .font(.system(size: 28, weight: .medium, design: .serif))
                        .foregroundStyle(InkTheme.ink)
                    Text(InkStreakMetadata.websiteHost)
                        .font(.system(size: 14, design: .serif))
                        .foregroundStyle(InkTheme.inkLight)

                    settingsRow("Privacy Policy", icon: "doc.text") {
                        openURL(InkStreakMetadata.privacyPolicyURL)
                    }
                    settingsRow("Contact Us", icon: "envelope") {
                        openURL(InkStreakMetadata.contactUsURL)
                    }
                }
                .padding(24)
            }
            .inkScreenStyle()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.light)
    }

    private func settingsRow(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon).foregroundStyle(InkTheme.terracotta)
                Text(title)
                    .font(.system(size: 17, design: .serif))
                    .foregroundStyle(InkTheme.ink)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .foregroundStyle(InkTheme.inkLight)
            }
            .padding()
            .background(InkTheme.mist)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}
