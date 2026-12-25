import Foundation
import Testing
@testable import AzukariSho

struct AskFlowTests {
    private func certificate(entries: [Entry] = []) -> Certificate {
        Certificate(id: 2, child: "りん", giver: "おばさん", amount: 5_000, receivedOn: .distantPast, entries: entries)
    }

    private func makeFlow(_ kind: EntryKind, title: String = "ゴーグル", amount: String = "1800") -> AskFlow {
        AskFlow(
            certificates: [certificate()],
            draft: AskDraft(kind: kind, certificateID: 2, title: title, amountText: amount)
        )
    }

    // MARK: 残り

    @Test func 残りは使った記録の分だけ減り銀行では減らない() {
        let target = certificate(entries: [
            Entry(kind: .bank, title: "銀行に入れた", amount: 5_000, date: .distantPast, isSealed: true),
            Entry(kind: .use, title: "ずかん", amount: 1_200, date: .distantPast, isSealed: true),
            Entry(kind: .past, title: "くつ", amount: 1_500, date: .distantPast, isSealed: false),
        ])
        #expect(target.remaining == 2_300)
    }

    // MARK: 種類 × 返事

    @Test(arguments: [
        (EntryKind.use, Reply.sealed, 3_200, true),
        (.use, .talk, 5_000, nil),
        (.past, .sealed, 3_200, true),
        (.past, .talk, 3_200, false),
        (.bank, .sealed, 5_000, true),
        (.bank, .talk, 5_000, nil),
    ] as [(EntryKind, Reply, Int, Bool?)])
    func 返事ごとの残りとはんこ(kind: EntryKind, reply: Reply, remaining: Int, isSealed: Bool?) {
        var flow = makeFlow(kind)
        flow.hand()
        flow.answer(reply)
        #expect(flow.certificates[0].remaining == remaining)
        #expect(flow.certificates[0].entries.first?.isSealed == isSealed)
        #expect(flow.certificates[0].entries.first?.kind == (isSealed == nil ? nil : kind))
    }

    @Test func 子どもに見せただけでは残りは減らない() {
        var flow = makeFlow(.use)
        flow.hand()
        #expect(flow.certificates[0].remaining == 5_000)
    }

    @Test func 二度押しても記録は1つ() {
        var flow = makeFlow(.use)
        flow.hand()
        flow.answer(.sealed)
        flow.answer(.sealed)
        #expect(flow.certificates[0].entries.count == 1)
    }

    @Test func 見せる前の返事は無視する() {
        var flow = makeFlow(.use)
        flow.answer(.sealed)
        #expect(flow.step == .drafting)
        #expect(flow.certificates[0].entries.isEmpty)
    }

    // MARK: 返事のあと

    @Test(arguments: [EntryKind.use, .bank])
    func 使う前に待ってと言われたら中身を直してもう一度聞ける(kind: EntryKind) {
        var flow = makeFlow(kind)
        let draft = flow.draft
        flow.hand()
        flow.answer(.talk)
        flow.resume()
        #expect(flow.step == .drafting)
        #expect(flow.draft == draft)
    }

    @Test(arguments: [(EntryKind.use, Reply.sealed), (.past, .sealed), (.past, .talk)] as [(EntryKind, Reply)])
    func 記録したあとは新しい中身から始まる(kind: EntryKind, reply: Reply) {
        var flow = makeFlow(kind)
        flow.hand()
        flow.answer(reply)
        flow.resume()
        #expect(flow.draft == AskDraft(certificateID: 2))
    }

    @Test func 使い切った預かり証は選べない() {
        var flow = makeFlow(.use, amount: "5000")
        flow.hand()
        flow.answer(.sealed)
        flow.resume()
        #expect(flow.available.isEmpty)
        #expect(flow.request == .failure(.noCertificate))
    }

    // MARK: 入力の確かめ

    @Test(arguments: [
        ("", "1800", AskDraft.Problem.noTitle),
        ("  ", "1800", .noTitle),
        ("ゴーグル", "", .noAmount),
        ("ゴーグル", "0", .noAmount),
        ("ゴーグル", "-100", .noAmount),
        ("ゴーグル", "たくさん", .noAmount),
        ("ゴーグル", "5001", .overRemaining(5_000)),
    ] as [(String, String, AskDraft.Problem)])
    func 足りない所があると渡せない(title: String, amount: String, problem: AskDraft.Problem) {
        var flow = makeFlow(.use, title: title, amount: amount)
        #expect(flow.request == .failure(problem))
        flow.hand()
        #expect(flow.step == .drafting)
    }

    @Test func 残りちょうどまでは渡せる() {
        var flow = makeFlow(.use, amount: "5000")
        flow.hand()
        #expect(flow.step != .drafting)
    }

    @Test func 銀行に入れるときは内容と金額がいらない() {
        var flow = makeFlow(.bank, title: "", amount: "")
        flow.hand()
        #expect(flow.step != .drafting)
    }

    @Test(arguments: ["1800", "1,800", "１８００", "1,800円", " 1800 ", "¥1800", "￥１，８００"])
    func いろいろな書き方の金額を読める(text: String) {
        #expect(AskDraft(amountText: text).amount == 1_800)
    }

    @Test func 金額は区切りと円を付けて見せる() {
        #expect(10_000.yen == "10,000円")
    }
}
