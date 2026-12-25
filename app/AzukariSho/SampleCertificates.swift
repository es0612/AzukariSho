import Foundation

extension [Certificate] {
    /// 「新しく預かる」画面ができるまでの、仮の預かり証。
    static var sample: [Certificate] {
        [
            Certificate(id: 1, child: "りん", giver: "おじいちゃん", amount: 10_000, receivedOn: day(1, 1), entries: [
                Entry(kind: .bank, title: "銀行に入れた", amount: 10_000, date: day(1, 8), isSealed: true),
                Entry(kind: .use, title: "じてんしゃ", amount: 6_000, date: day(4, 2), isSealed: true),
            ]),
            Certificate(id: 2, child: "りん", giver: "おばさん", amount: 5_000, receivedOn: day(1, 2)),
            Certificate(id: 3, child: "そら", giver: "おじいちゃん", amount: 3_000, receivedOn: day(1, 1)),
        ]
    }

    private static func day(_ month: Int, _ day: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: month, day: day)) ?? .distantPast
    }
}
