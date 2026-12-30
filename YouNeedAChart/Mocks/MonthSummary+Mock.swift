import Foundation
import SwiftYNAB

#if DEBUG
extension Array where Element == MonthSummary {
    static var preview: [MonthSummary] {
        [
            .mock("2026-01-01", income: 8_894_440, budgeted: 8_702_600, activity: -7_710_530, age: 66),
            .mock("2026-02-01", income: 10_790_700, budgeted: 10_716_390, activity: -9_653_180, age: 67),
            .mock("2026-03-01", income: 6_730_390, budgeted: 8_384_040, activity: -8_686_670, age: 66),
            .mock("2026-04-01", income: 10_111_720, budgeted: 10_111_250, activity: -8_783_860, age: 64),
            .mock("2026-05-01", income: 13_260_110, budgeted: 13_220_710, activity: -10_496_060, age: 66),
            .mock("2026-06-01", income: 8_939_440, budgeted: 8_680_260, activity: -10_016_210, age: 67),
            .mock("2026-07-01", income: 9_050_820, budgeted: 9_220_580, activity: -8_846_190, age: 69),
            .mock("2026-08-01", income: 6_872_620, budgeted: 6_851_910, activity: -7_776_090, age: 96),
            .mock("2026-09-01", income: 6_955_550, budgeted: 6_980_390, activity: -7_806_000, age: 96),
            .mock("2026-10-01", income: 7_471_020, budgeted: 7_416_350, activity: -7_183_670, age: 98),
            .mock("2026-11-01", income: 6_887_760, budgeted: 6_874_220, activity: -8_664_690, age: 96),
            .mock("2026-12-01", income: 10_857_630, budgeted: 11_611_390, activity: -7_286_250, age: 93)
        ]
    }
}

extension MonthSummary {
    /// Amounts are in milliunits; formatted and decimal fields are derived from them.
    static func mock(
        _ month: String,
        income: Int,
        budgeted: Int,
        activity: Int,
        age: Int
    ) -> MonthSummary {
        func decimal(_ milliunits: Int) -> Decimal { Decimal(milliunits) / 1000 }
        func formatted(_ milliunits: Int) -> String {
            (milliunits < 0 ? "-€" : "€") + String(format: "%.2f", Double(abs(milliunits)) / 1000)
        }

        return MonthSummary(
            month: month,
            note: nil,
            income: income,
            incomeFormatted: formatted(income),
            incomeCurrency: decimal(income),
            budgeted: budgeted,
            budgetedFormatted: formatted(budgeted),
            budgetedCurrency: decimal(budgeted),
            activity: activity,
            activityFormatted: formatted(activity),
            activityCurrency: decimal(activity),
            toBeBudgeted: 0,
            toBeBudgetedFormatted: formatted(0),
            toBeBudgetedCurrency: 0,
            ageOfMoney: age,
            deleted: false
        )
    }
}
#endif
