import SwiftUI
import SwiftYNAB
import Charts
import Dependencies

struct CategoryDetailsView: View {
    let category: SwiftYNAB.Category

    var body: some View {
        Form {
            LabeledContent("Balance", value: category.balanceFormatted ?? "--")
            LabeledContent("Activity", value: category.activityFormatted ?? "--")
            LabeledContent("Budget", value: category.budgetedFormatted ?? "--")

//            if let previousMonth = previous.last {
//                Section("Previous") {
//                    LabeledContent("Balance", value: previousMonth.balanceFormatted ?? "--")
//                    LabeledContent("Activity", value: previousMonth.activityFormatted ?? "--")
//                    LabeledContent("Budget", value: previousMonth.budgetedFormatted ?? "--")
//                }
//            }

            Section("Goal") {
                LabeledContent("Type", value: category.goalType ?? "--")
                LabeledContent("Target", value: category.goalTargetFormatted ?? "--")
                LabeledContent("Funded", value: category.goalOverallFundedFormatted ?? "--")
                LabeledContent("Left", value: category.goalOverallLeftFormatted ?? "--")
                LabeledContent("Completion", value: category.goalPercentageComplete?.formatted(.percent) ?? "--")
            }
        }
        .navigationTitle(category.name)
    }
}

struct MultiCategoryDetailsView: View {
    let categories: [SwiftYNAB.Category]
    let currencyFormat: CurrencyFormat?
    var currencyFormatter: CurrencyFormatter? { currencyFormat.map(CurrencyFormatter.init) }

    var totalSpent: Int {
        categories.map(\.activity).reduce(0, +)
    }

    var body: some View {
        Form {
            Section("Split") {
                Chart {
                    ForEach(categories, id: \.id) { category in
                        SectorMark(
                            angle: .value("Activity", -category.activity),
                            innerRadius: .ratio(0.6)
                        )
                        .foregroundStyle(
                            by: .value("Category", category.name)
                        )
                    }
                }
                .aspectRatio(1.6, contentMode: .fit)
                .chartLegend(position: .trailing, alignment: .center)
                .chartBackground { proxy in
                    GeometryReader { geometry in
                        if let plotFrame = proxy.plotFrame {
                            let frame = geometry[plotFrame]

                            VStack(spacing: 2) {
                                Text("Spent")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(currencyFormatter?.currencyString(from: totalSpent) ?? "--")
                                    .font(.headline)
                                    .minimumScaleFactor(0.5)
                                    .lineLimit(1)
                            }
                            // 55% of the diameter fits inside a 60% hole
                            .frame(width: min(frame.width, frame.height) * 0.55)
                            .position(x: frame.midX, y: frame.midY)
                        }
                    }
                }
            }

            Section("Categories (\(categories.count))") {
                ForEach(categories, id: \.id) { category in
                    Text(category.name)
                }
            }

            Section("Total") {
                LabeledContent("Balance", value: formattedTotal(\.balance) ?? "--")
                LabeledContent("Activity", value: formattedTotal(\.activity) ?? "--")
                LabeledContent("Budget", value: formattedTotal(\.budgeted) ?? "--")
            }
        }
        .navigationTitle("Multiple categories")
    }

    private func formattedTotal(_ keyPath: KeyPath<SwiftYNAB.Category, Int>) -> String? {
        let total = categories.reduce(into: 0) { $0 += $1[keyPath: keyPath] }
        return currencyFormatter?.currencyString(from: total)
    }
}

#if DEBUG
#Preview {
    MultiCategoryDetailsView(
        categories: .preview,
        currencyFormat: .preview
    )
}
#endif
