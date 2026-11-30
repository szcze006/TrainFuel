import Charts
import SwiftUI

// MARK: - WEEKLY CALCULATIONS

struct WeeklyWorkoutTotal: Identifiable {
    let start: Date
    let workouts: Int
    let minutes: Int

    var id: Date { start }
}

struct WorkoutStreak {
    let weeks: Int
    // True when every earlier week in the period met the goal
    let mayBeLonger: Bool
}

struct WorkoutAverages {
    let recent: Double
    // nil when there are no workouts in the earlier 4 weeks
    let earlier: Double?
}

enum TrendMetric: String, CaseIterable, Identifiable {
    case workouts = "Workouts"
    case minutes = "Minutes"

    var id: String { rawValue }

    func value(for week: WeeklyWorkoutTotal) -> Int {
        switch self {
        case .workouts:
            return week.workouts
        case .minutes:
            return week.minutes
        }
    }
}

// Kept separate from the screen code so the results are easier to check.
enum WorkoutTrends {

    // The current week plus the 11 before it
    static let weekCount = 12

    static func firstWeekStart(
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Date {
        let currentWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start
            ?? calendar.startOfDay(for: now)

        return calendar.date(
            byAdding: .weekOfYear,
            value: -(weekCount - 1),
            to: currentWeek
        ) ?? currentWeek
    }

    // Oldest week first, including weeks with no workouts
    static func weeklyTotals(
        _ workouts: [WorkoutEntry],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [WeeklyWorkoutTotal] {
        let firstWeek = firstWeekStart(now: now, calendar: calendar)

        return (0..<weekCount).compactMap { offset -> WeeklyWorkoutTotal? in
            guard
                let start = calendar.date(byAdding: .weekOfYear, value: offset, to: firstWeek),
                let end = calendar.date(byAdding: .weekOfYear, value: 1, to: start)
            else {
                return nil
            }

            let weekWorkouts = workouts.filter { $0.date >= start && $0.date < end }

            return WeeklyWorkoutTotal(
                start: start,
                workouts: weekWorkouts.count,
                minutes: weekWorkouts.reduce(0) { $0 + $1.duration }
            )
        }
    }

    // The last week in the list is the current one. It can add to the streak but not break it.
    static func streak(_ weeks: [WeeklyWorkoutTotal], goal: Int) -> WorkoutStreak {
        guard let currentWeek = weeks.last else {
            return WorkoutStreak(weeks: 0, mayBeLonger: false)
        }

        let fullWeeks = weeks.dropLast()
        let fullWeeksMet = fullWeeks.reversed().prefix(while: { $0.workouts >= goal }).count
        let currentWeekMet = currentWeek.workouts >= goal

        return WorkoutStreak(
            weeks: fullWeeksMet + (currentWeekMet ? 1 : 0),
            mayBeLonger: !fullWeeks.isEmpty && fullWeeksMet == fullWeeks.count
        )
    }

    // Leaves out the current week because it isn't finished
    static func averages(
        _ weeks: [WeeklyWorkoutTotal],
        metric: TrendMetric
    ) -> WorkoutAverages {
        let fullWeeks = Array(weeks.dropLast())
        let recentWeeks = Array(fullWeeks.suffix(4))
        let earlierWeeks = Array(fullWeeks.dropLast(4).suffix(4))
        let hasEarlierWorkouts = earlierWeeks.contains { $0.workouts > 0 }

        return WorkoutAverages(
            recent: average(recentWeeks, metric: metric),
            earlier: hasEarlierWorkouts ? average(earlierWeeks, metric: metric) : nil
        )
    }

    private static func average(
        _ weeks: [WeeklyWorkoutTotal],
        metric: TrendMetric
    ) -> Double {
        guard !weeks.isEmpty else {
            return 0
        }

        let total = weeks.reduce(0) { $0 + metric.value(for: $1) }
        return Double(total) / Double(weeks.count)
    }
}

// MARK: - WEEKLY TRENDS CARD

struct WeeklyTrendsCard: View {

    @ObservedObject var workoutStore: WorkoutStore
    let weeklyGoal: Int

    @State private var metric: TrendMetric = .workouts

    private var goal: Int { max(1, weeklyGoal) }

    var body: some View {

        let firstWeek = WorkoutTrends.firstWeekStart()
        let hasHistory = workoutStore.hasHistory(since: firstWeek)

        VStack(alignment: .leading, spacing: 14) {

            Text("Weekly Trends")
                .font(.title2.bold())

            if hasHistory {

                trendsContent(
                    WorkoutTrends.weeklyTotals(workoutStore.workouts)
                )

            } else if workoutStore.historyLoadFailed {

                Text("Couldn't load your workout history. Check your connection and try again.")
                    .foregroundStyle(Color.secondary)

                Button("Try Again") {
                    workoutStore.loadHistory(since: firstWeek)
                }
                .fontWeight(.semibold)
                .foregroundStyle(Color.trainBlue)

            } else {

                ProgressView("Loading workout history...")
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        // Runs when the card appears, and again if either value changes
        .task(id: [workoutStore.hasLoadedWorkouts, hasHistory]) {
            workoutStore.loadHistory(since: WorkoutTrends.firstWeekStart())
        }
    }

    @ViewBuilder
    private func trendsContent(_ weeks: [WeeklyWorkoutTotal]) -> some View {

        if weeks.allSatisfy({ $0.workouts == 0 }) {

            Text("No workouts in the last \(WorkoutTrends.weekCount) weeks. Log one in Fitness to get started.")
                .foregroundStyle(Color.secondary)

        } else {

            streakSummary(weeks)

            Picker("Trend", selection: $metric) {
                ForEach(TrendMetric.allCases) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            .pickerStyle(.segmented)

            weeklyChart(weeks)

            Text(chartCaption)
                .font(.caption)
                .foregroundStyle(Color.secondary)

            Divider()

            averageSummary(weeks)
        }
    }

    // MARK: Streak

    private func streakSummary(_ weeks: [WeeklyWorkoutTotal]) -> some View {

        let streak = WorkoutTrends.streak(weeks, goal: goal)
        let workoutsThisWeek = weeks.last?.workouts ?? 0

        return VStack(alignment: .leading, spacing: 4) {

            Label(streakText(streak), systemImage: "flame.fill")
                .font(.title3.bold())
                .foregroundStyle(Color.trainBlue)

            Text("This week: \(workoutsThisWeek) of \(goal) \(goal == 1 ? "workout" : "workouts")")
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
        }
    }

    private func streakText(_ streak: WorkoutStreak) -> String {

        guard streak.weeks > 0 else {
            return "No streak yet"
        }

        if streak.mayBeLonger {
            return "\(streak.weeks)+ week streak"
        }

        return "\(streak.weeks) week streak"
    }

    // MARK: Chart

    private var chartCaption: String {

        let currentWeekNote = "The last bar is this week so far."

        if metric == .workouts {
            return "Dashed line: your goal of \(goal) per week. \(currentWeekNote)"
        }

        return currentWeekNote
    }

    private func weeklyChart(_ weeks: [WeeklyWorkoutTotal]) -> some View {

        let yValues = yAxisValues(weeks)
        let top = yValues.last ?? 1

        // Label every third week so the dates don't overlap
        let labelDates = weeks.enumerated()
            .filter { $0.offset % 3 == 0 }
            .map { $0.element.start }

        return Chart {

            ForEach(weeks) { week in

                BarMark(
                    x: .value("Week", week.start, unit: .weekOfYear),
                    y: .value(metric.rawValue, metric.value(for: week))
                )
                .foregroundStyle(Color.trainBlue)
                .accessibilityLabel(
                    "Week of \(week.start.formatted(.dateTime.month(.wide).day()))"
                )
                .accessibilityValue(
                    "\(metric.value(for: week)) \(metric.rawValue.lowercased())"
                )
            }

            if metric == .workouts {

                RuleMark(y: .value("Goal", goal))
                    .foregroundStyle(Color.orange)
                    .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 4]))
                    .accessibilityLabel("Weekly goal")
                    .accessibilityValue("\(goal) workouts")
            }
        }
        .chartYScale(domain: 0...top)
        .chartYAxis {
            AxisMarks(values: yValues)
        }
        .chartXAxis {
            AxisMarks(values: labelDates) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
            }
        }
        .frame(height: 200)
    }

    // Uses whole numbers, and leaves room for the goal line
    private func yAxisValues(_ weeks: [WeeklyWorkoutTotal]) -> [Int] {

        let highestValue = weeks.map { metric.value(for: $0) }.max() ?? 0
        let highestMark = max(highestValue, metric == .workouts ? goal : 0, 1)
        var step = (highestMark + 3) / 4

        // Use steps of 15 minutes, such as 15, 30 or 45
        if metric == .minutes {
            step = ((step + 14) / 15) * 15
        }

        return (0...4).map { $0 * step }
    }

    // MARK: Averages

    private func averageSummary(_ weeks: [WeeklyWorkoutTotal]) -> some View {

        let averages = WorkoutTrends.averages(weeks, metric: metric)
        let unit = metric == .workouts ? "workouts" : "min"

        return VStack(alignment: .leading, spacing: 4) {

            Text("Last 4 full weeks")
                .font(.headline)

            Text("Average: \(formatted(averages.recent)) \(unit) per week")

            Text(comparisonText(averages, unit: unit))
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
        }
    }

    private func comparisonText(
        _ averages: WorkoutAverages,
        unit: String
    ) -> String {

        guard let earlier = averages.earlier else {
            return "Not enough history to compare with the 4 weeks before."
        }

        let difference = averages.recent - earlier

        if difference == 0 {
            return "Same as the 4 weeks before."
        }

        let direction = difference > 0 ? "Up" : "Down"
        return "\(direction) \(formatted(abs(difference))) from the 4 weeks before (\(formatted(earlier)) \(unit) per week)."
    }

    private func formatted(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)))
    }
}
