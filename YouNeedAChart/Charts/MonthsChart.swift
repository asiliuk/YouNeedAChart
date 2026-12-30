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
            ForEach(months.recent(6), id: \.month) { month in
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

#Preview(traits: .sizeThatFitsLayout) {
    MonthsChart(months: .preview, currencyFormat: .preview)
        .frame(width: 400, height: 200)

    MonthsDiffChart(months: .preview, currencyFormat: .preview)
        .frame(width: 400, height: 200)
}
