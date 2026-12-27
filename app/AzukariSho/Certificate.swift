import Foundation

/// 預かったお金の行き先の種類。
enum EntryKind: CaseIterable, Hashable, Sendable {
    /// これから使う。
    case use
    /// もう使った。あとから報告する。
    case past
    /// 銀行に入れる。場所が変わるだけで、残りは減らない。
    case bank
}

/// 預かり証に残る、お金の行き先の記録。
struct Entry: Equatable, Sendable {
    let kind: EntryKind
    let title: String
    let amount: Int
    let date: Date
    /// 子どものはんこがあるか。無いものは、まだ話し中。
    let isSealed: Bool

    /// この記録で残りから減る金額。
    var deduction: Int {
        kind == .bank ? 0 : amount
    }
}

/// もらった1件ごとに出す預かり証。
struct Certificate: Identifiable, Equatable, Sendable {
    /// 「第1号」の番号。
    let id: Int
    let child: String
    let giver: String
    let amount: Int
    let receivedOn: Date
    var entries: [Entry] = []

    var remaining: Int {
        amount - entries.reduce(0) { $0 + $1.deduction }
    }
}

extension Int {
    /// 「5,000円」の形。
    var yen: String {
        formatted(.number.locale(Locale(identifier: "ja_JP"))) + "円"
    }
}
