//
//  SuggestionWordsSettingsView.swift
//  ClipKeyboard
//
//  설정 ▸ 키보드 ▸ 추천 낱말. 자판으로 앞부분을 치면 위 띠에 뜰 낱말을 사람이 직접 넣고 지운다(`SuggestionWords`).
//
//  사용자 요청에서 왔다(2026-12): "앱에서 사용자가 직접 키보드를 치다가 추천으로 뜰 여러 단어들을 설정할 수 있게."
//  한 칸에 쉼표 · 줄바꿈으로 여럿을 한 번에 넣을 수 있다.
//

import SwiftUI
import LeeoKit

struct SuggestionWordsSettingsView: View {
    @Environment(\.appTheme) private var theme
    @State private var words: [String] = SuggestionWords.load()
    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        List {
            Section {
                HStack(spacing: 8) {
                    TextField(NSLocalizedString("낱말 넣기 (쉼표로 여럿)", comment: "Suggestion words: text field placeholder; several words can be separated by commas"),
                              text: $draft)
                        .focused($focused)
                        .submitLabel(.done)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .onSubmit(add)
                    Button(NSLocalizedString("추가", comment: "Add button"), action: add)
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            } footer: {
                Text(NSLocalizedString("클립키보드 자판으로 앞 두 글자 이상을 치면 위 띠에 이 낱말이 떠요. 누르면 친 글자 대신 들어가요. 이 아이폰에만 남아요.",
                                       comment: "Suggestion words: explains when the words appear while typing and that they stay on this iPhone"))
            }

            if !words.isEmpty {
                Section {
                    ForEach(words, id: \.self) { word in
                        Text(word).foregroundColor(theme.text)
                    }
                    .onDelete { offsets in
                        words.remove(atOffsets: offsets)
                        SuggestionWords.save(words)
                    }
                    .onMove { from, to in
                        words.move(fromOffsets: from, toOffset: to)
                        SuggestionWords.save(words)
                    }
                } header: {
                    Text(String(format: NSLocalizedString("넣어 둔 낱말 %d개", comment: "Suggestion words: list header with count. %d is the number of words"),
                                words.count))
                } footer: {
                    Text(NSLocalizedString("여럿이 맞으면 위에 있는 낱말이 먼저 떠요. 밀어서 지울 수 있어요.",
                                           comment: "Suggestion words: list footer, order matters and swipe to delete"))
                }
            }
        }
        .navigationTitle(NSLocalizedString("추천 낱말", comment: "Settings: screen title for custom words suggested while typing"))
        .toolbar { if !words.isEmpty { EditButton() } }
    }

    private func add() {
        let next = SuggestionWords.adding(draft, to: words)
        if next != words {
            HapticManager.shared.light()
            words = next
            SuggestionWords.save(words)
        }
        draft = ""
        focused = true
    }
}
