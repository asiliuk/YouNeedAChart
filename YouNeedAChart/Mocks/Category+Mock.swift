import Foundation
import SwiftYNAB

#if DEBUG
// "Category" alone can clash with the Objective-C runtime type, so qualify it
extension Array where Element == SwiftYNAB.Category {
    static var preview: [SwiftYNAB.Category] {
        [
            .mock("1", "Groceries", budgeted: 600_000, activity: -542_350),
            .mock("2", "Rent", budgeted: 1_650_000, activity: -1_650_000),
            .mock("3", "Dining Out", budgeted: 200_000, activity: -265_800),   // overspent
            .mock("4", "Transport", budgeted: 180_000, activity: -96_400),
            .mock("5", "Entertainment", budgeted: 150_000, activity: -118_990)
        ]
    }
}

private extension SwiftYNAB.Category {
    /// Amounts are in milliunits; negative activity is spending.
    static func mock(_ id: String, _ name: String, budgeted: Int, activity: Int) -> SwiftYNAB.Category {
        func decimal(_ milliunits: Int) -> Decimal { Decimal(milliunits) / 1000 }
        func formatted(_ milliunits: Int) -> String {
            (milliunits < 0 ? "-€" : "€") + String(format: "%.2f", Double(abs(milliunits)) / 1000)
        }
        let balance = budgeted + activity

        return SwiftYNAB.Category(
            id: id,
            categoryGroupId: "group-1",
            categoryGroupName: "Everyday",
            name: name,
            hidden: false,
            originalCategoryGroupId: nil,
            note: nil,
            budgeted: budgeted,
            activity: activity,
            balance: balance,
            balanceFormatted: formatted(balance),
            balanceCurrency: decimal(balance),
            activityFormatted: formatted(activity),
            activityCurrency: decimal(activity),
            budgetedFormatted: formatted(budgeted),
            budgetedCurrency: decimal(budgeted),
            goalType: nil,
            goalNeedsWholeAmount: nil,
            goalDay: nil,
            goalCadence: nil,
            goalCadenceFrequency: nil,
            goalCreationMonth: nil,
            goalTarget: nil,
            goalTargetFormatted: nil,
            goalTargetCurrency: nil,
            goalTargetMonth: nil,
            goalTargetDate: nil,
            goalPercentageComplete: nil,
            goalMonthsToBudget: nil,
            goalUnderFunded: nil,
            goalUnderFundedFormatted: nil,
            goalUnderFundedCurrency: nil,
            goalOverallFunded: nil,
            goalOverallFundedFormatted: nil,
            goalOverallFundedCurrency: nil,
            goalOverallLeft: nil,
            goalOverallLeftFormatted: nil,
            goalOverallLeftCurrency: nil,
            goalSnoozedAt: nil,
            deleted: false
        )
    }
}
#endif
