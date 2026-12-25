import Foundation

/// 親が入れている途中の中身。
struct AskDraft: Equatable, Sendable {
    /// 子どもに渡す前に、足りない・直す所。
    enum Problem: Error, Equatable {
        case noCertificate
        case noTitle
        case noAmount
        case overRemaining(Int)

        var message: String {
            switch self {
            case .noCertificate: "どのお金かを選ぶ"
            case .noTitle: "何に使うかを書く"
            case .noAmount: "金額を数字で書く"
            case .overRemaining(let remaining): "残りの\(remaining.yen)までにする"
            }
        }
    }

    var kind: EntryKind = .use
    var certificateID: Certificate.ID?
    var title = ""
    var amountText = ""

    /// 全角の数字や「5,000円」も読む。0 以下と、数字でないものは読まない。
    var amount: Int? {
        let digits = amountText
            .precomposedStringWithCompatibilityMapping
            .filter { !$0.isWhitespace && !",円¥".contains($0) }
        guard let value = Int(digits), value > 0 else { return nil }
        return value
    }

    /// 子どもに見せられる中身になっていれば、お願いにする。
    func request(from certificates: [Certificate]) -> Result<AskRequest, Problem> {
        guard let certificate = certificates.first(where: { $0.id == certificateID }),
              certificate.remaining > 0
        else { return .failure(.noCertificate) }

        if kind == .bank {
            return .success(AskRequest(
                kind: kind, certificate: certificate, title: "銀行に入れた", amount: certificate.remaining
            ))
        }

        let title = self.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return .failure(.noTitle) }
        guard let amount else { return .failure(.noAmount) }
        guard amount <= certificate.remaining else {
            return .failure(.overRemaining(certificate.remaining))
        }
        return .success(AskRequest(kind: kind, certificate: certificate, title: title, amount: amount))
    }
}
