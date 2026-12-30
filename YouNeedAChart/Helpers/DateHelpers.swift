import Foundation

extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        let components = dateComponents([.year, .month], from: date)
        return self.date(from: components)!
    }
}

extension Date {
    var ynabISOMonth: String {
        ISO8601Format(.ynabMonth)
    }

    static func from(ynabISOMonth: String) -> Date? {
        try? Date(ynabISOMonth, strategy: Date.ISO8601FormatStyle.ynabMonth)
    }
}

private extension Date.ISO8601FormatStyle {
    static var ynabMonth: Self {
        Date.ISO8601FormatStyle(timeZone: .current)
            .year()
            .month()
            .day()
    }
}
