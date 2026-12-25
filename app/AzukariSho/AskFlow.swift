import Foundation

/// 子どもの返事。
enum Reply: Hashable, Sendable {
    /// 「いいよ」「きいたよ」。はんこを押した。
    case sealed
    /// 「まって、はなしたい」「もっと ききたい」。
    case talk
}

/// 子どもに見せるお願い、または報告。
struct AskRequest: Equatable, Sendable {
    let kind: EntryKind
    /// 見せた時点の預かり証。
    let certificate: Certificate
    let title: String
    let amount: Int

    var remainingAfter: Int {
        kind == .bank ? certificate.remaining : certificate.remaining - amount
    }

    /// 返事のあとに残す記録。使う前に「まって」と言われたら、何も残さない。
    func entry(for reply: Reply, on date: Date) -> Entry? {
        switch (kind, reply) {
        case (.use, .talk), (.bank, .talk):
            nil
        case (.past, .talk), (_, .sealed):
            Entry(kind: kind, title: title, amount: amount, date: date, isSealed: reply == .sealed)
        }
    }
}

/// 「親が入れる → 子どもに見せる → 返事」の進み方。残りが減るのは返事のときだけ。
struct AskFlow: Equatable, Sendable {
    enum Step: Equatable, Sendable {
        case drafting
        case asking(AskRequest)
        case answered(AskRequest, Reply)
    }

    private(set) var certificates: [Certificate]
    private(set) var step: Step = .drafting
    var draft: AskDraft

    init(certificates: [Certificate], draft: AskDraft = AskDraft()) {
        self.certificates = certificates
        self.draft = draft
        if self.draft.certificateID == nil {
            self.draft.certificateID = available.first?.id
        }
    }

    /// 残りがあって、使う相談ができる預かり証。
    var available: [Certificate] {
        certificates.filter { $0.remaining > 0 }
    }

    var request: Result<AskRequest, AskDraft.Problem> {
        draft.request(from: certificates)
    }

    /// 子どもに見せる。足りない所があれば進まない。
    mutating func hand() {
        guard step == .drafting, case .success(let request) = request else { return }
        step = .asking(request)
    }

    mutating func answer(_ reply: Reply, on date: Date = .now) {
        guard case .asking(let request) = step else { return }
        if let entry = request.entry(for: reply, on: date),
           let index = certificates.firstIndex(where: { $0.id == request.certificate.id }) {
            certificates[index].entries.append(entry)
        }
        step = .answered(request, reply)
    }

    /// 返事のあとに戻る。まだ使っていない相談なら中身を残して直せる。それ以外は新しく始める。
    mutating func resume() {
        guard case .answered(let request, let reply) = step else { return }
        if request.entry(for: reply, on: .now) != nil {
            draft = AskDraft(certificateID: available.first?.id)
        }
        step = .drafting
    }
}
