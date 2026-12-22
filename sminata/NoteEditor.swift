//

import SwiftUI

/// 줄바꿈을 입력할 수 있는 여러 줄 입력 칸. 일정의 계획과 결과에 쓴다.
/// 글 사이에 링크 카드를 넣을 수 있도록 카드 앞뒤의 글을 입력 칸 여러 개로 나눠 이어 그린다.
struct NoteEditor: View {
    /// 카드를 넣거나 고치는 시트의 내용.
    private struct CardInput: Identifiable {
        let id = UUID()
        /// 고칠 카드의 위치. 새로 넣을 때는 `nil`이다.
        var index: Int?
        var title = ""
        var address = ""
    }

    let title: String
    @Binding var text: String
    let prompt: String

    @State private var document: NoteDocument
    @State private var selections: [NoteDocument.Passage.ID: TextSelection] = [:]
    /// 마지막으로 입력하던 글. 버튼을 누르느라 입력 칸을 벗어나도 카드를 넣을 위치를 기억한다.
    @State private var lastPassage: NoteDocument.Passage.ID?
    @State private var input: CardInput?
    @State private var nextFocus: NoteDocument.Passage.ID?
    @FocusState private var focus: NoteDocument.Passage.ID?

    init(title: String, text: Binding<String>, prompt: String) {
        self.title = title
        _text = text
        self.prompt = prompt
        _document = State(initialValue: NoteDocument(text.wrappedValue))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(document.passages.enumerated()), id: \.element.id) { index, passage in
                if index > 0 {
                    card(at: index - 1)
                }
                editor(of: passage)
            }
        }
        // 줄 사이의 선이 카드 제목에 맞춰 짧아지지 않게 한다.
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
        .onChange(of: focus) {
            if let focus { lastPassage = focus }
        }
#if os(iOS)
        .toolbar {
            if focus != nil {
                ToolbarItem(placement: .keyboard) { insertButton }
            }
        }
#endif
        .sheet(item: $input) {
            focus = nextFocus
            nextFocus = nil
        } content: { input in
            NoteCardForm(isNew: input.index == nil, title: input.title, address: input.address) { card in
                if let index = input.index {
                    document.replaceCard(at: index, with: card)
                } else {
                    insert(card)
                }
                text = document.string
            }
        }
        insertButton
            .rowButtonStyle()
    }

    private var insertButton: some View {
        Button("링크 넣기", systemImage: "link") {
            input = CardInput(title: selectedText)
        }
    }

    private func editor(of passage: NoteDocument.Passage) -> some View {
        TextEditor(text: Binding {
            document.text(of: passage.id)
        } set: {
            document.setText($0, of: passage.id)
            text = document.string
        }, selection: $selections[passage.id])
            .focused($focus, equals: passage.id)
            .font(.body)
            .scrollDisabled(true)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minHeight: document.cards.isEmpty ? 80 : 44, alignment: .top)
            .background {
                // 입력 칸은 글 높이만큼만 차지하므로, 그 아래 빈 곳을 눌러도 입력하게 한다.
                Color.clear
                    .contentShape(.rect)
                    .onTapGesture { focus = passage.id }
            }
            .scrollContentBackground(.hidden)
            .accessibilityLabel(title)
            .overlay(alignment: .topLeading) {
                if document.cards.isEmpty && passage.text.isEmpty {
                    Text(prompt)
                        .foregroundStyle(.tertiary)
                        .padding(Self.textInset)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }

    private func card(at index: Int) -> some View {
        let card = document.cards[index]
        return HStack(spacing: Spacing.small) {
            LinkCardContent(title: card.title, url: card.url)
                .accessibilityElement(children: .combine)
            Menu("링크 편집", systemImage: "ellipsis.circle") {
                Button("수정", systemImage: "pencil") {
                    input = CardInput(index: index, title: card.title, address: card.url.absoluteString)
                }
                Button("삭제", systemImage: "trash", role: .destructive) {
                    selections[document.passages[index].id] = nil
                    document.removeCard(at: index)
                    text = document.string
                }
            }
            .labelStyle(.iconOnly)
            .menuIndicator(.hidden)
            .buttonStyle(.borderless)
            .fixedSize()
            .touchTarget()
            .help("링크 편집")
        }
        .padding(.vertical, Spacing.small)
    }

    /// 마지막으로 입력하던 글에서 고른 범위. 커서만 있으면 빈 범위다.
    private var selectedRange: Range<String.Index>? {
        guard let lastPassage, case .selection(let range) = selections[lastPassage]?.indices else { return nil }
        return range
    }

    private var selectedText: String {
        guard let lastPassage, let selectedRange else { return "" }
        return String(document.text(of: lastPassage)[selectedRange])
    }

    private func insert(_ card: NoteCard) {
        // 고른 글은 지우지 않고 그 뒤에 넣는다.
        let position = selectedRange?.upperBound
        // 글을 나누면 이전 위치가 글의 범위를 벗어날 수 있으므로 먼저 지운다.
        if let lastPassage { selections[lastPassage] = nil }
        let next = document.insert(card, into: lastPassage, at: position)
        selections[next] = TextSelection(insertionPoint: document.text(of: next).startIndex)
        nextFocus = next
    }

    /// `TextEditor`가 글 둘레에 두는 여백. 예시 글을 입력 위치에 맞춘다.
    private static let textInset: EdgeInsets = {
#if os(macOS)
        EdgeInsets(top: 0, leading: 5, bottom: 0, trailing: 5)
#else
        EdgeInsets(top: 8, leading: 5, bottom: 8, trailing: 5)
#endif
    }()
}

/// 카드로 넣을 링크의 제목과 주소를 입력하는 화면.
private struct NoteCardForm: View {
    @Environment(\.dismiss) private var dismiss

    let isNew: Bool
    @State var title: String
    @State var address: String
    let save: (NoteCard) -> Void

    var body: some View {
        let url = NoteCard.url(from: address)
        NavigationStack {
            Form {
                Section {
                    TextField("주소", text: $address, prompt: Text(verbatim: "https://"))
                        .accessibilityLabel("주소")
                        .autocorrectionDisabled()
#if !os(macOS)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
#endif
                    TextField("제목", text: $title, prompt: Text("제목(선택)"))
                        .accessibilityLabel("제목")
                } footer: {
                    if !address.isEmpty && url == nil {
                        Text(verbatim: "https://로 시작하는 웹 주소를 적어 주세요")
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isNew ? "링크 넣기" : "링크 수정")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isNew ? "넣기" : "완료") {
                        if let url { save(NoteCard(title: title, url: url)) }
                        dismiss()
                    }
                    .disabled(url == nil)
                }
            }
        }
#if os(macOS)
        .frame(width: SheetSize.width)
#else
        .presentationDetents([.medium, .large])
#endif
    }
}
