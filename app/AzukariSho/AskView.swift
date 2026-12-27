import SwiftUI

/// 使う前に、子どもに見せてはんこをもらう画面。
struct AskView: View {
    @State private var flow: AskFlow

    init(flow: AskFlow) {
        _flow = State(initialValue: flow)
    }

    var body: some View {
        switch flow.step {
        case .drafting:
            AskDraftView(flow: $flow)
        case .asking(let request):
            AskingView(request: request) { flow.answer($0) }
        case .answered(let request, let reply):
            AnsweredView(request: request, reply: reply) { flow.resume() }
        }
    }
}

/// 親が中身を入れる画面。
private struct AskDraftView: View {
    @Binding var flow: AskFlow

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("種類", selection: $flow.draft.kind) {
                        ForEach(EntryKind.allCases, id: \.self) { kind in
                            Text(kind.label).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text(flow.draft.kind.note)
                }

                Section("だれの、どのお金？") {
                    if flow.available.isEmpty {
                        Text("残りのある預かり証がありません")
                    } else {
                        Picker("だれの、どのお金？", selection: $flow.draft.certificateID) {
                            ForEach(flow.available) { certificate in
                                Text("\(certificate.child)・\(certificate.giver)から\n残り \(certificate.remaining.yen)")
                                    .tag(Certificate.ID?.some(certificate.id))
                            }
                        }
                        .pickerStyle(.inline)
                        .labelsHidden()
                    }
                }

                if flow.draft.kind != .bank {
                    Section("何に") {
                        TextField("例：スイミングのゴーグル", text: $flow.draft.title)
                            .accessibilityLabel("何に")
                    }
                    Section("いくら") {
                        TextField("例：1800", text: $flow.draft.amountText)
                            .keyboardType(.numberPad)
                            .accessibilityLabel("いくら")
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("使う前に、本人に聞く")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) { handButton }
        }
        .tint(.parentAccent)
    }

    @ViewBuilder
    private var handButton: some View {
        Group {
            switch flow.request {
            case .success(let request):
                Button {
                    flow.hand()
                } label: {
                    Text("\(request.certificate.child)さんに画面をわたす")
                        .frame(maxWidth: .infinity, minHeight: 36)
                }
                .buttonStyle(.borderedProminent)
                .tint(.parent)
            case .failure(let problem):
                Text(problem.message)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 12))
            }
        }
        .font(.headline)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

/// 子どもに渡して、返事をもらう画面。
private struct AskingView: View {
    let request: AskRequest
    let onReply: (Reply) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AccessibilityFocusState private var isHeadlineFocused: Bool

    var body: some View {
        VStack(spacing: 16) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("\(request.certificate.child)さんへ　親から \(request.kind == .past ? "ほうこく" : "おねがい")")
                        .font(.subheadline.bold())
                    Text(request.question.keepingWords)
                        .accessibilityLabel(request.question)
                        .font(.system(.largeTitle, design: .serif).bold())
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($isHeadlineFocused)
                    RemainingCard(request: request)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            // 返事は、文字を大きくしても画面の外に出さない。
            replies
        }
        .foregroundStyle(.white)
        .padding(20)
        .background(Color.seal, ignoresSafeAreaEdges: .all)
        .onAppear { isHeadlineFocused = true }
    }

    private var replies: some View {
        VStack(spacing: 20) {
            Button { onReply(.sealed) } label: {
                Text("\(request.kind == .past ? "きいたよ" : "いいよ")\nぽん")
            }
            .buttonStyle(SealButtonStyle(isWide: dynamicTypeSize.isAccessibilitySize))
            .accessibilityLabel("\(request.kind == .past ? "きいたよ" : "いいよ")。はんこを おす")

            Button { onReply(.talk) } label: {
                Text(request.kind == .past ? "もっと ききたい" : "まって、はなしたい")
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .overlay {
                        RoundedRectangle(cornerRadius: 12).strokeBorder(.white, lineWidth: 2)
                    }
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
    }
}

/// 返事のあとの画面。
private struct AnsweredView: View {
    let request: AskRequest
    let reply: Reply
    let onResume: () -> Void

    @AccessibilityFocusState private var isHeadlineFocused: Bool

    var body: some View {
        VStack(spacing: 16) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("第\(request.certificate.id)号　\(request.certificate.giver)から")
                        .font(.subheadline.bold())
                    Text(request.outcome(for: reply).keepingWords)
                        .accessibilityLabel(request.outcome(for: reply))
                        .font(.system(.largeTitle, design: .serif).bold())
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($isHeadlineFocused)
                    if reply == .sealed {
                        StampedSeal(name: request.certificate.child)
                            .frame(maxWidth: .infinity, minHeight: 240)
                            .background(Color.paper, in: .rect(cornerRadius: 4))
                    }
                    Text(request.remainingNote(for: reply))
                        .font(.headline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)

            Button(action: onResume) {
                Text(request.canRevise(after: reply) ? "話して、中身を直す" : "別のお金のことを聞く")
                    .font(.headline)
                    .foregroundStyle(Color.seal)
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(.white, in: .rect(cornerRadius: 12))
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(.white)
        .padding(20)
        .background(Color.seal, ignoresSafeAreaEdges: .all)
        .onAppear { isHeadlineFocused = true }
    }
}

/// 使う前と、使ったあとの残り。
private struct RemainingCard: View {
    let request: AskRequest

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                before
                Image(systemName: "arrowtriangle.right.fill")
                after
            }
            VStack(spacing: 8) {
                before
                Image(systemName: "arrowtriangle.down.fill")
                after
            }
        }
        .font(.subheadline.bold())
        .foregroundStyle(Color.ink)
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Color.paper, in: .rect(cornerRadius: 4))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(request.certificate.giver)からの お金。いまの のこり \(request.certificate.remaining.yen)。そのあと \(request.remainingAfter.yen)"
        )
    }

    private var before: some View {
        amount("\(request.certificate.giver)から", request.certificate.remaining)
    }

    private var after: some View {
        amount("そのあと", request.remainingAfter)
    }

    private func amount(_ title: String, _ value: Int) -> some View {
        VStack(spacing: 2) {
            Text(title)
            Text(value.yen)
                .font(.system(.title2, design: .serif).bold())
        }
        .fixedSize(horizontal: true, vertical: false)
        .frame(maxWidth: .infinity)
    }
}

/// 押すと沈む、大きなはんこ。文字が大きいときは横長にする。
private struct SealButtonStyle: ButtonStyle {
    let isWide: Bool

    func makeBody(configuration: Configuration) -> some View {
        let shape = isWide ? AnyShape(.capsule) : AnyShape(.circle)
        configuration.label
            .font(.system(.title2, design: .serif).bold())
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.seal)
            .padding(12)
            .frame(minWidth: 158, maxWidth: isWide ? .infinity : 158, minHeight: isWide ? 88 : 158)
            .background(.white, in: shape)
            .contentShape(shape)
            .offset(y: configuration.isPressed ? 5 : 0)
            .background { shape.fill(Color.sealShadow).offset(y: 7) }
    }
}

/// 押されたはんこ。
private struct StampedSeal: View {
    let name: String

    @State private var isStamped = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(name)
            .font(.system(size: 46, weight: .bold, design: .serif))
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .padding(14)
            .frame(width: 148, height: 148)
            .overlay { Circle().strokeBorder(lineWidth: 7) }
            .foregroundStyle(Color.seal)
            .rotationEffect(.degrees(-7))
            .scaleEffect(isStamped || reduceMotion ? 1 : 1.7)
            .opacity(isStamped || reduceMotion ? 1 : 0)
            .sensoryFeedback(.impact(weight: .heavy), trigger: isStamped)
            .onAppear {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.28)) { isStamped = true }
            }
            .accessibilityLabel("\(name)のはんこ")
    }
}

private extension EntryKind {
    var label: String {
        switch self {
        case .use: "これから使う"
        case .past: "もう使った"
        case .bank: "銀行に入れる"
        }
    }

    var note: String {
        switch self {
        case .use: "はんこが出るまで、残りは減りません。"
        case .past: "先に使ってしまったときも、そのまま伝えます。「あとから報告」として残ります。"
        case .bank: "場所が変わるだけで、残りは減りません。"
        }
    }
}

private extension AskRequest {
    var question: String {
        switch kind {
        case .use: "\(title)に \(amount.yen) 使って いい？"
        case .past: "\(title)に \(amount.yen) 使ったよ"
        case .bank: "\(amount.yen)を 銀行に 入れて いい？"
        }
    }

    func outcome(for reply: Reply) -> String {
        switch (kind, reply) {
        case (.use, .sealed): "ありがとう。\n大事に 使うね"
        case (.past, .sealed): "きいて くれて ありがとう"
        case (.bank, .sealed): "銀行に 入れておくね"
        case (.past, .talk): "記録は 残したよ。\nふたりで 話そう"
        case (.use, .talk): "まだ 使わないよ。\nふたりで 話そう"
        case (.bank, .talk): "まだ 入れないよ。\nふたりで 話そう"
        }
    }

    func remainingNote(for reply: Reply) -> String {
        canRevise(after: reply)
            ? "のこりは \(certificate.remaining.yen)の まま"
            : "のこりは \(remainingAfter.yen)"
    }

    /// 何も記録していないので、中身を直してもう一度聞ける。
    func canRevise(after reply: Reply) -> Bool {
        entry(for: reply, on: .now) == nil
    }
}

private extension String {
    /// 分かち書きの空白のところでだけ折り返すように、言葉の中の文字をつなぐ。1行に入らない長い言葉は途中で折り返す。
    var keepingWords: String {
        split(separator: " ", omittingEmptySubsequences: false)
            .map { $0.map(String.init).joined(separator: "\u{2060}") }
            .joined(separator: " ")
    }
}

#if DEBUG
#Preview {
    AskView(flow: AskFlow(certificates: .sample))
}
#endif
