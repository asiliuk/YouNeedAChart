import SwiftUI
import SwiftYNAB

struct CategoryDetailsView: View {
    let category: SwiftYNAB.Category

    var body: some View {
        Form {
            LabeledContent("Balance", value: category.balanceFormatted ?? "--")
            LabeledContent("Activity", value: category.activityFormatted ?? "--")
            LabeledContent("Budget", value: category.budgetedFormatted ?? "--")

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
    let currencyFormatter: CurrencyFormatter?

    var body: some View {
        Form {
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
