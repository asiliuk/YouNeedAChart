import SwiftUI
import Charts
import SwiftYNAB
import Dependencies

struct MonthsChart: View {
    let months: [MonthSummary]
    let currencyFormat: CurrencyFormat?
    @State private var selectedMonth: String?

    var body: some View {
        Chart{
            ForEach(months.recent(6), id: \.month) { month in
                BarMark(
                    x: .value("Month", month.month),
                    y: .value("Amount", month.income),
                    width: .fixed(20)
                )
                .foregroundStyle(by: .value("Type", "Earning"))
                .position(by: .value("Type", "Earning"), span: .fixed(30))

                BarMark(
                    x: .value("Month", month.month),
                    y: .value("Amount", -month.activity),
                    width: .fixed(20)
                )
                .foregroundStyle(by: .value("Type", "Spending"))
                .position(by: .value("Type", "Spending"), span: .fixed(30))
            }

            if let selectedMonth, let summary = months.first(where: { $0.month == selectedMonth }) {
                RuleMark(x: .value("Month", selectedMonth))
                    .foregroundStyle(.secondary)
                    .annotation(
                        position: .top,
                        spacing: 4,
                        overflowResolution: .init(
                            x: .fit(to: .chart),
                            y: .fit(to: .chart)
                        )
                    ) {
                        RulerAnnotation {
                            if let date = Date.from(ynabISOMonth: selectedMonth) {
                                Text(date, format: .dateTime.month(.wide)).font(.caption.bold())
                            }
                            Text("Earning: \(summary.incomeFormatted ?? "--")")
                            Text("Spending: \(summary.activityFormatted ?? "--")")
                        }
                    }
            }
        }
        .chartForegroundStyleScale(["Earning": Color.green, "Spending": Color.red])
        .chartLegend(position: .bottom, alignment: .center)
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 8)) { value in   // exactly 3 lines
                let isMajor = value.index.isMultiple(of: 2)

                AxisGridLine()
                    .foregroundStyle(.gray.opacity(isMajor ? 0.5 : 0.15))

                if isMajor {
                    AxisValueLabel {
                        if let number = value.as(Int.self), let formatted = currencyFormat?.compactString(fromMilliunits: number) {
                            Text(formatted)
                        }
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic) { value in
                AxisValueLabel {
                    if let iso = value.as(String.self), let date = Date.from(ynabISOMonth: iso) {
                        Text(date, format: .dateTime.month(.abbreviated))
                    }
                }
            }
        }
        .chartXSelection(value: $selectedMonth)
        .sensoryFeedback(.selection, trigger: selectedMonth)
    }
}

struct MonthsDiffChart: View {
    @Dependency(\.calendar) var calendar
    @Dependency(\.date.now) var now

    let months: [MonthSummary]
    let currencyFormat: CurrencyFormat?
    var currencyFormatter: CurrencyFormatter? { currencyFormat.map(CurrencyFormatter.init) }
    @State private var selectedMonth: String?

    var body: some View {
        Chart{
            ForEach(months.recent(12), id: \.month) { month in
                BarMark(
                    x: .value("Month", month.month),
                    y: .value("Amount", month.income + month.activity),
                )
                .foregroundStyle(month.income >= -month.activity ? .blue : .red)
            }

            if let selectedMonth, let summary = months.first(where: { $0.month == selectedMonth }) {
                RuleMark(x: .value("Month", selectedMonth))
                    .foregroundStyle(.secondary)
                    .annotation(
                        position: .top,
                        spacing: 4,
                        overflowResolution: .init(
                            x: .fit(to: .chart),
                            y: .fit(to: .chart)
                        )
                    ) {
                        RulerAnnotation {
                            if let date = Date.from(ynabISOMonth: selectedMonth) {
                                Text(date, format: .dateTime.month(.wide)).font(.caption.bold())
                            }

                            Text("Diff: \(currencyFormatter?.currencyString(from: summary.income + summary.activity) ?? "--")")
                        }
                    }
            }
        }
        .chartYAxis {
            AxisMarks { value in

                AxisGridLine()

                AxisValueLabel {
                    if let number = value.as(Int.self), let formatted = currencyFormat?.compactString(fromMilliunits: number) {
                        Text(formatted)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic) { value in
                AxisValueLabel {
                    if let iso = value.as(String.self), let date = Date.from(ynabISOMonth: iso) {
                        Text(date, format: .dateTime.month(.abbreviated))
                    }
                }
            }
        }
        .chartXSelection(value: $selectedMonth)
        .sensoryFeedback(.selection, trigger: selectedMonth)
    }
}

struct MonthsWaterfallDiffChart: View {
    @Dependency(\.calendar) var calendar
    @Dependency(\.date.now) var now

    let months: [MonthSummary]
    let currencyFormat: CurrencyFormat?
    var currencyFormatter: CurrencyFormatter? { currencyFormat.map(CurrencyFormatter.init) }
    @State private var selectedMonth: String?

    private struct Entry: Identifiable {
        var id: String { month }
        let month: String
        let start: Int
        let end: Int
    }

    var body: some View {
        Chart{
            ForEach(entries) { entry in
                let up = entry.end >= entry.start

                BarMark(
                    x: .value("Month", entry.month),
                    yStart: .value("Before", entry.start),
                    yEnd: .value("After", entry.end),
                    width: .ratio(0.9)
                )
                .foregroundStyle(up ? Color.green : Color.red)
                .cornerRadius(3)
            }

            ForEach(entries) { entry in
                LineMark(x: .value("Month", entry.month),
                         y: .value("Trend", entry.end))
                .foregroundStyle(selectedMonth == nil ? Color.primary : Color.primary.opacity(0.2))
                .lineStyle(StrokeStyle(lineWidth: 2))
                .interpolationMethod(.cardinal)

                if selectedMonth == nil {
                    PointMark(
                        x: .value("Month", entry.month),
                        y: .value("Trend", entry.end)
                    )
                    .foregroundStyle(Color.primary)
                }
            }

            if let selectedMonth, let entry = entries.first(where: { $0.month == selectedMonth }) {
                RuleMark(x: .value("Month", selectedMonth))
                    .foregroundStyle(.secondary)

                let diff = entry.end - entry.start

                PointMark(
                    x: .value("Month", entry.month),
                    y: .value("Trend", entry.end)
                )
                .foregroundStyle(Color.primary)
                .symbolSize(70)
                .annotation(
                    position: diff > 0 ? .top : .bottom,
                    spacing: 4,
                    overflowResolution: .init(y: .fit(to: .chart))
                ) {
                    Text(currencyFormat?.compactString(fromMilliunits: diff, alwaysShowSign: true) ?? "--")
                        .font(.caption2.bold())
                        .foregroundStyle(Color.primary)
                        .padding(4)
                        .background(.background, in: Capsule())
                        .shadow(radius: 5)
                }
            }
        }
        .chartYAxis {
            AxisMarks { value in

                AxisGridLine()

                AxisValueLabel {
                    if let number = value.as(Int.self), let formatted = currencyFormat?.compactString(fromMilliunits: number) {
                        Text(formatted)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic) { value in
                AxisValueLabel {
                    if let iso = value.as(String.self), let date = Date.from(ynabISOMonth: iso) {
                        Text(date, format: .dateTime.month(.abbreviated))
                    }
                }
            }
        }
        .chartXSelection(value: $selectedMonth)
        .sensoryFeedback(.selection, trigger: selectedMonth)
    }

    private var entries: [Entry] {
        months.recent(12).reduce(into: []) { partialResult, month in
            let previousEnd = partialResult.last?.end ?? 0
            partialResult.append(Entry(
                month: month.month,
                start: previousEnd,
                end: previousEnd + month.income + month.activity
            ))
        }
    }
}

private struct RulerAnnotation<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading) {
            content
        }
        .font(.caption)
        .fixedSize(horizontal: true, vertical: true)
        .padding(10)
        .background(in: RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
    }
}

private extension [MonthSummary] {
    func recent(_ count: Int) -> [MonthSummary] {
        @Dependency(\.calendar) var calendar
        @Dependency(\.date.now) var now

        let currentMonth = calendar.startOfMonth(for: now)
        let entries = self.lazy
            .filter { month in
                guard let date = Date.from(ynabISOMonth: month.month) else { return false }
                return date <= currentMonth
            }
            .suffix(count)

        return Array(entries)
    }
}

#if DEBUG
#Preview("Income vs Expense", traits: .sizeThatFitsLayout) {
    MonthsChart(months: .preview, currencyFormat: .preview)
        .frame(width: 400, height: 200)
}

#Preview("Diff", traits: .sizeThatFitsLayout) {
    MonthsDiffChart(months: .preview, currencyFormat: .preview)
        .frame(width: 400, height: 200)
}

#Preview("Waterfall", traits: .sizeThatFitsLayout) {
    MonthsWaterfallDiffChart(months: .preview, currencyFormat: .preview)
        .frame(width: 400, height: 200)
}
#endif
