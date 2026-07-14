import SwiftUI

struct InkRiverView: View {
    let coordinator: InkStreakCoordinator
    @State private var daily: [RiverDay] = []
    @State private var currentStreak = 0
    @State private var quietDays = 0
    @State private var totalDrops = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                header
                summaryRow
                riverCard
                legend
                recentList
            }
            .padding(20)
        }
        .inkScreenStyle()
        .navigationTitle("River")
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(.light)
        .task { await load() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Ink River")
                .font(.system(size: 28, weight: .medium, design: .serif))
                .foregroundStyle(InkTheme.ink)
            Text("Your last 21 days as a single current. Wide = heavy reading. Breaks = missed days.")
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(InkTheme.inkLight)
        }
    }

    private var summaryRow: some View {
        HStack(spacing: 10) {
            metric("Streak", "\(currentStreak)d")
            metric("Quiet", "\(quietDays)d")
            metric("Drops", "\(totalDrops)")
        }
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, design: .serif))
                .foregroundStyle(InkTheme.inkLight)
            Text(value)
                .font(.system(size: 20, weight: .semibold, design: .serif))
                .foregroundStyle(InkTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(InkTheme.mist.opacity(0.7))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var riverCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Canvas { context, size in
                drawRiver(context: context, size: size)
            }
            .frame(height: 220)
            .background(
                LinearGradient(
                    colors: [InkTheme.wash, InkTheme.paper, InkTheme.mist],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(InkTheme.mist, lineWidth: 1)
            )

            HStack {
                Text(daily.first?.date ?? Date(), format: .dateTime.month(.abbreviated).day())
                Spacer()
                Text("today")
            }
            .font(.system(size: 11, design: .serif))
            .foregroundStyle(InkTheme.inkLight)
        }
    }

    private func drawRiver(context: GraphicsContext, size: CGSize) {
        guard daily.count > 1 else { return }
        var context = context
        let maxPages = max(daily.map(\.pages).max() ?? 1, 1)
        let step = size.width / CGFloat(daily.count - 1)
        let midY = size.height * 0.52

        var bed = Path()
        bed.move(to: CGPoint(x: 0, y: midY))
        bed.addLine(to: CGPoint(x: size.width, y: midY))
        context.stroke(bed, with: .color(InkTheme.mist), style: StrokeStyle(lineWidth: 10, lineCap: .round))

        var runStart: Int?
        for (index, day) in daily.enumerated() {
            if day.pages > 0 {
                if runStart == nil { runStart = index }
            } else if let start = runStart {
                strokeRun(from: start, to: index - 1, step: step, midY: midY, maxPages: maxPages, context: &context)
                runStart = nil
            }
        }
        if let start = runStart {
            strokeRun(from: start, to: daily.count - 1, step: step, midY: midY, maxPages: maxPages, context: &context)
        }

        for (index, day) in daily.enumerated() {
            let x = CGFloat(index) * step
            if day.pages == 0 {
                let gap = Path(ellipseIn: CGRect(x: x - 3, y: midY - 3, width: 6, height: 6))
                context.stroke(gap, with: .color(InkTheme.terracotta.opacity(0.55)), lineWidth: 1.2)
            } else {
                let radius = 4 + CGFloat(day.pages) / CGFloat(maxPages) * 10
                let blot = Path(ellipseIn: CGRect(x: x - radius / 2, y: midY - radius / 2, width: radius, height: radius))
                context.fill(blot, with: .color(InkTheme.ink.opacity(0.75)))
            }
        }
    }

    private func strokeRun(
        from start: Int,
        to end: Int,
        step: CGFloat,
        midY: CGFloat,
        maxPages: Int,
        context: inout GraphicsContext
    ) {
        guard start <= end else { return }
        var path = Path()
        for index in start...end {
            let day = daily[index]
            let x = CGFloat(index) * step
            let amp = CGFloat(day.pages) / CGFloat(maxPages)
            let y = midY - (reduceMotion ? 0 : amp * 18)
            if index == start {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                let prevX = CGFloat(index - 1) * step
                path.addQuadCurve(
                    to: CGPoint(x: x, y: y),
                    control: CGPoint(x: (prevX + x) / 2, y: y - 8)
                )
            }
        }
        let avg = daily[start...end].map(\.pages).reduce(0, +) / max(end - start + 1, 1)
        let width = 4 + CGFloat(avg) / CGFloat(maxPages) * 16
        context.stroke(
            path,
            with: .color(InkTheme.terracotta.opacity(0.9)),
            style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
        )
        context.stroke(
            path,
            with: .color(InkTheme.ink.opacity(0.55)),
            style: StrokeStyle(lineWidth: max(2, width * 0.45), lineCap: .round, lineJoin: .round)
        )
    }

    private var legend: some View {
        VStack(alignment: .leading, spacing: 8) {
            legendRow(color: InkTheme.terracotta, text: "Flowing ink — consecutive reading days")
            legendRow(color: InkTheme.ink, text: "Pools — how many pages that day")
            legendRow(color: InkTheme.terracotta.opacity(0.6), text: "Dry rings — days you skipped")
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(InkTheme.mist.opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func legendRow(color: Color, text: String) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(text)
                .font(.system(size: 13, design: .serif))
                .foregroundStyle(InkTheme.ink)
        }
    }

    private var recentList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent current")
                .font(.system(size: 16, weight: .semibold, design: .serif))
                .foregroundStyle(InkTheme.ink)
            ForEach(daily.suffix(7).reversed()) { day in
                HStack {
                    Text(day.date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                        .foregroundStyle(InkTheme.ink)
                    Spacer()
                    if day.pages == 0 {
                        Text("silent")
                            .foregroundStyle(InkTheme.terracotta)
                    } else {
                        Text("\(day.pages) drops")
                            .foregroundStyle(InkTheme.inkLight)
                    }
                }
                .font(.system(size: 14, design: .serif))
            }
        }
    }

    private func load() async {
        let sessions = (try? await coordinator.makeRepository().fetchSessions(for: nil)) ?? []
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let start = calendar.date(byAdding: .day, value: -20, to: today) else { return }

        var bucket: [Date: Int] = [:]
        for session in sessions {
            let day = calendar.startOfDay(for: session.date)
            bucket[day, default: 0] += session.pagesRead
        }

        var days: [RiverDay] = []
        var cursor = start
        while cursor <= today {
            days.append(RiverDay(id: cursor, date: cursor, pages: bucket[cursor, default: 0]))
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        daily = days
        totalDrops = days.reduce(0) { $0 + $1.pages }
        quietDays = days.filter { $0.pages == 0 }.count

        var streak = 0
        for day in days.reversed() {
            if day.pages > 0 { streak += 1 } else { break }
        }
        currentStreak = streak
    }
}

private struct RiverDay: Identifiable {
    let id: Date
    let date: Date
    let pages: Int
}
