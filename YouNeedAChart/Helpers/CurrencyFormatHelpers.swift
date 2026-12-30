import Foundation
import SwiftYNAB

extension CurrencyFormat {
    func compactString(from amount: Decimal, locale: Locale = .current) -> String {
        amount.formatted(
            .currency(code: isoCode)
            .notation(.compactName)
            .precision(.fractionLength(0...1))
            .locale(locale)
        )
    }

    func compactString(fromMilliunits amount: Int, locale: Locale = .current) -> String {
        compactString(from: Decimal(amount) / 1000, locale: locale)
    }
}
