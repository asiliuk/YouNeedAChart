import Foundation
import SwiftYNAB

#if DEBUG
extension CurrencyFormat {
    static let preview = CurrencyFormat(
        isoCode: "EUR",
        exampleFormat: "123,456.78",
        decimalDigits: 2,
        decimalSeparator: ".",
        symbolFirst: true,
        groupSeparator: ",",
        currencySymbol: "€",
        displaySymbol: true
    )
}
#endif
