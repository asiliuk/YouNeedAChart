import Foundation
import SwiftYNAB

extension CurrencyFormat {
    func compactString(
        from amount: Decimal,
        locale: Locale = .current,
        alwaysShowSign: Bool = false
    ) -> String {
        let maxDecimals = abs(amount) < 999.5 ? 0 : 1

        return amount.formatted(
            .currency(code: isoCode)
            .notation(.compactName)
            .precision(.fractionLength(0...maxDecimals))
            .locale(locale)
            .sign(strategy: alwaysShowSign ? .always(showZero: false) : .automatic)
        )
    }

    func compactString(
        fromMilliunits amount: Int,
        locale: Locale = .current,
        alwaysShowSign: Bool = false
    ) -> String {
        compactString(
            from: Decimal(amount) / 1000,
            locale: locale,
            alwaysShowSign: alwaysShowSign
        )
    }
}
