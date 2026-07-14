import SwiftUI

struct TypographicJournalView: View {
    let coordinator: InkStreakCoordinator
    @State private var stats: InkStreakReadingStats?
    @State private var reflections: [Reflection] = []
    @State private var viscosity: ViscositySnapshot?
    @State private var draft = ""
    @State private var mood: ReflectionMood = .calm

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                Text("Journal")
                    .font(InkTheme.serifTitle)
                    .foregroundStyle(InkTheme.ink)

                if let stats {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(stats.totalPages)")
                            .font(.system(size: 72, weight: .light, design: .serif))
                            .foregroundStyle(InkTheme.ink)
                        Text("pages kept")
                            .font(InkTheme.serifBody)
                            .foregroundStyle(InkTheme.inkLight)
                        Text("streak \(stats.currentStreak)  ·  best \(stats.bestStreak)")
                            .font(.system(size: 14, design: .serif))
                            .foregroundStyle(InkTheme.terracotta)
                            .padding(.top, 6)
                    }
                }

                if let viscosity {
                    Text("Ink still flows at \(viscosity.value) after \(viscosity.missedDays) quiet day\(viscosity.missedDays == 1 ? "" : "s").")
                        .font(.system(size: 15, design: .serif))
                        .foregroundStyle(InkTheme.inkLight)
                }

                VStack(alignment: .leading, spacing: 14) {
                    Text("Today’s line")
                        .font(InkTheme.serifHeadline)
                        .foregroundStyle(InkTheme.ink)
                    TextField("What stayed with you…", text: $draft, axis: .vertical)
                        .lineLimit(3...6)
                        .font(.system(size: 17, design: .serif))
                        .padding(12)
                        .background(InkTheme.mist.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    HStack(spacing: 8) {
                        ForEach(ReflectionMood.allCases, id: \.self) { item in
                            Button {
                                mood = item
                            } label: {
                                Text(item.rawValue)
                                    .font(.system(size: 13, design: .serif))
                                    .foregroundStyle(mood == item ? InkTheme.paper : InkTheme.ink)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(mood == item ? InkTheme.ink : InkTheme.mist.opacity(0.7))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Button("Keep") {
                        Task { await saveReflection() }
                    }
                    .buttonStyle(InkBlotButtonStyle(filled: true))
                    .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                if !reflections.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Earlier")
                            .font(InkTheme.serifHeadline)
                            .foregroundStyle(InkTheme.ink)
                        ForEach(reflections) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(item.text)
                                    .font(.system(size: 16, design: .serif))
                                    .foregroundStyle(InkTheme.ink)
                                Text("\(item.mood.rawValue) · \(item.createdAt.formatted(date: .abbreviated, time: .omitted))")
                                    .font(.system(size: 12, design: .serif))
                                    .foregroundStyle(InkTheme.inkLight)
                            }
                            .padding(.vertical, 4)
                            Divider().overlay(InkTheme.mist)
                        }
                    }
                }
            }
            .padding(24)
        }
        .inkScreenStyle()
        .task { await load() }
    }

    private func load() async {
        stats = try? await InkStreakFactory.shared.makeGetStatsUseCase().execute()
        let book = try? await coordinator.makeRepository().fetchActive()
        reflections = (try? await coordinator.makeRepository().fetchReflections(for: book?.id)) ?? []
        let sessions = (try? await coordinator.makeRepository().fetchSessions(for: nil)) ?? []
        let ritual = (try? await coordinator.makeRepository().fetchRituals())?.first
        viscosity = coordinator.makeViscosityUseCase().execute(sessions: sessions, ritual: ritual)
    }

    private func saveReflection() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let book = try? await coordinator.makeRepository().fetchActive(), !text.isEmpty else { return }
        _ = try? await coordinator.makeAddReflectionUseCase().execute(bookId: book.id, text: text, mood: mood)
        draft = ""
        await load()
    }
}
