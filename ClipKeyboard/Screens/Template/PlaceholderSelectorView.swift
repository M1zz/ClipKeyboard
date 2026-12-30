//
//  PlaceholderSelectorView.swift
//  ClipKeyboard
//
//  Created by Leeo on 12/11/25.
//

import SwiftUI
import LeeoKit

// 빈칸 선택 뷰 (수정 가능)
struct PlaceholderSelectorView: View {
    let placeholder: String
    let sourceMemoId: UUID
    let sourceMemoTitle: String
    @Binding var selectedValue: String
    /// 미리보기 칩을 탭해 이 박스로 포커스가 옮겨졌을 때 강조 테두리 표시
    var isHighlighted: Bool = false
    /// Form 섹션 안에 넣을 때 - 자체 회색 카드/패딩을 끄고 섹션의 흰 카드에 자연스럽게 녹인다.
    var embedded: Bool = false
    @Environment(\.appTheme) private var theme

    @State private var values: [PlaceholderValue] = []
    @State private var newValue: String = ""
    @State private var showDeleteConfirm: PlaceholderValue?
    @State private var showDeleteAlert: Bool = false

    /// v4.0.8: 토큰명에 금액/amount/price 등이 있으면 numberPad
    private var isNumericToken: Bool {
        TemplateVariableProcessor.isNumericToken(placeholder)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(placeholder.strippingTemplateBraces)
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundColor(theme.textMuted)

                // 타입 뱃지
                HStack(spacing: 4) {
                    Image(systemName: isNumericToken ? "number" : "list.bullet")
                        .font(.body.weight(.semibold))
                    Text(isNumericToken
                         ? NSLocalizedString("숫자 입력", comment: "Numeric placeholder badge")
                         : NSLocalizedString("선택지", comment: "Selection placeholder badge"))
                        .font(.body.weight(.semibold))
                }
                // 키컬러가 녹색이 되면서 "선택지"의 시스템 녹색과 붙어 버렸다.
                // 두 뱃지는 한눈에 갈려야 하므로 선택지 쪽을 인디고로 뗀다.
                .foregroundColor(isNumericToken ? .accentColor : .indigo)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background((isNumericToken ? Color.accentColor : Color.indigo).opacity(0.12))
                .cornerRadius(theme.radiusXs)
            }

            if isNumericToken {
                // 금액 등 숫자 토큰: 저장하지 않고 입력값을 바로 사용한다.
                // (다시 쓸 일 없는 1회성 값이라 저장 목록을 만들지 않음)
                TextField(NSLocalizedString("값을 입력해주세요", comment: "Direct value input placeholder"), text: $selectedValue)
                    .clipRoundedField()
                    .font(.body)
                    #if os(iOS)
                    .keyboardType(.numberPad)
                    #endif
            } else {
                // 값 목록 (저장된 값 칩)
                if values.isEmpty {
                    // ⚠️ 예전에는 주황색 경고문 한 줄만 있었다. 처음 만든 템플릿을 눌러보면
                    //    빈칸에 뭘 넣어야 하는지 알 수 없어서 여기서 멈춘다.
                    //    **어떻게 생긴 값인지 보여 주는 것**이 설명보다 빠르다.
                    let examples = PlaceholderExamples.suggestions(for: placeholder)
                    if examples.isEmpty {
                        // 빈칸 이름을 못 알아본 경우. 엉뚱한 예시를 지어내느니 안내만 한다.
                        Text(NSLocalizedString("아래에서 값을 추가하세요", comment: "Add value hint"))
                            .font(.body)
                            .foregroundColor(theme.textMuted)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(theme.surfaceAlt)
                            .cornerRadius(theme.radiusSm)
                    } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(NSLocalizedString("이런 값을 넣어요", comment: "Placeholder examples header"))
                            .font(.footnote.weight(.semibold))
                            .foregroundColor(theme.textMuted)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(examples, id: \.self) { example in
                                    Button {
                                        // 예시는 **누를 때에만** 내 값이 된다. 미리 넣어 두면
                                        // 쓴 적 없는 값이 목록에 쌓인다.
                                        MemoStore.shared.addPlaceholderValue(
                                            example, for: placeholder,
                                            sourceMemoId: sourceMemoId, sourceMemoTitle: sourceMemoTitle
                                        )
                                        loadValues()
                                        selectedValue = example
                                    } label: {
                                        Text(example)
                                            .font(.body)
                                            .foregroundColor(theme.textMuted)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(
                                                RoundedRectangle(cornerRadius: theme.radiusLg, style: .continuous)
                                                    .strokeBorder(theme.divider,
                                                                  style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                                            )
                                    }
                                    .accessibilityHint(NSLocalizedString("탭하면 이 값으로 저장됩니다",
                                                                        comment: "Placeholder example chip hint"))
                                }
                            }
                        }

                        Text(NSLocalizedString("예시예요. 누르면 내 값으로 저장돼요.", comment: "Placeholder examples footnote"))
                            .font(.caption)
                            .foregroundColor(theme.textFaint)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.surfaceAlt)
                    .cornerRadius(theme.radiusSm)
                    }
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(values) { placeholderValue in
                                HStack(spacing: 6) {
                                    let isSelected = selectedValue == placeholderValue.value
                                    Button {
                                        selectedValue = placeholderValue.value
                                    } label: {
                                        Text(placeholderValue.value)
                                            .font(.body.weight(isSelected ? .semibold : .regular))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(isSelected ? Color.accentColor : theme.surfaceAlt)
                                            .foregroundColor(isSelected ? .white : .primary)
                                            .cornerRadius(theme.radiusLg)
                                    }
                                    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                                    .accessibilityHint(isSelected
                                        ? NSLocalizedString("현재 선택됨", comment: "Filter chip: currently selected")
                                        : NSLocalizedString("탭하면 이 값으로 설정됩니다", comment: "Placeholder value chip hint"))

                                    Button {
                                        showDeleteConfirm = placeholderValue
                                        showDeleteAlert = true
                                    } label: {
                                        Image(systemName: AppSymbol.xmarkCircleFill)
                                            .font(.body)
                                            .foregroundColor(.red)
                                    }
                                    .accessibilityLabel(String(format: NSLocalizedString("%@ 삭제", comment: "Delete value label"), placeholderValue.value))
                                    .accessibilityHint(NSLocalizedString("이 저장된 값을 삭제합니다", comment: "Delete placeholder value hint"))
                                }
                            }
                        }
                    }
                }

                // 값 추가 입력 (저장형 토큰만)
                HStack(spacing: 8) {
                    TextField(NSLocalizedString("새로운 값을 추가해주세요", comment: "New value input placeholder"), text: $newValue)
                        .clipRoundedField()
                        .font(.body)

                    Button {
                        if !newValue.isEmpty && !values.contains(where: { $0.value == newValue }) {
                            MemoStore.shared.addPlaceholderValue(
                                newValue,
                                for: placeholder,
                                sourceMemoId: sourceMemoId,
                                sourceMemoTitle: sourceMemoTitle
                            )
                            loadValues()
                            selectedValue = newValue
                            newValue = ""
                        }
                    } label: {
                        Text(NSLocalizedString("추가", comment: "Add button"))
                            .font(.body)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(newValue.isEmpty ? Color.gray : Color.accentColor)
                            .foregroundColor(.white)
                            .cornerRadius(theme.radiusSm)
                    }
                    .disabled(newValue.isEmpty)
                    .accessibilityHint(NSLocalizedString("새 값을 목록에 추가합니다", comment: "Add value button hint"))
                }
            }
        }
        .embeddableCard(embedded: embedded, isHighlighted: isHighlighted, theme: theme)
        .animation(.easeInOut(duration: 0.25), value: isHighlighted)
        .onAppear {
            print("🎬 [PlaceholderSelectorView] onAppear - 빈칸: \(placeholder)")
            loadValues()
            print("✅ [PlaceholderSelectorView] onAppear 완료 - 로드된 값: \(values.count)개, 선택된 값: '\(selectedValue)'")
        }
        .alert(NSLocalizedString("삭제 확인", comment: "Delete confirmation title"),
               isPresented: $showDeleteAlert) {
            Button(NSLocalizedString("취소", comment: "Cancel"), role: .cancel) {
                showDeleteConfirm = nil
            }
            Button(NSLocalizedString("삭제", comment: "Delete"), role: .destructive) {
                if let v = showDeleteConfirm {
                    MemoStore.shared.deletePlaceholderValue(valueId: v.id, for: placeholder)
                    loadValues()
                    if selectedValue == v.value { selectedValue = "" }
                }
                showDeleteConfirm = nil
            }
        } message: {
            if let v = showDeleteConfirm {
                Text(String(format: NSLocalizedString("'%@'을(를) 삭제하시겠습니까?", comment: "Delete confirmation message"), v.value))
            }
        }
    }

    private func loadValues() {
        print("   📥 [PlaceholderSelectorView.loadValues] 값 로드 중...")
        values = MemoStore.shared.loadPlaceholderValues(for: placeholder)
        print("   ✅ [PlaceholderSelectorView.loadValues] 완료 - \(values.count)개")
    }
}

// 빈칸 관리
/// **빈칸 관리** - 빈칸을 이름 기준으로 늘어놓는다.
///
/// ⚠️ **밀어 넣는 화면이다(push).** 예전에는 시트로 띄웠는데, 안에서 다시 빈칸 하나를
///    열고 이름을 바꾸느라 시트 위에 시트가 쌓였다. 설정에서 들어오는 길과도 모양이 달랐다.
///    스스로 `NavigationStack` 을 만들지 않는다 - 부르는 쪽의 스택에 그대로 얹힌다.
///
/// ⚠️ 예전에는 **템플릿을 먼저 고르게** 했다. 그 순서가 거짓말을 했다.
///    값은 `placeholder_values_{이름}` 에 저장되므로 처음부터 이름 기준이고, 새해인사의
///    `{이름}` 과 안부의 `{이름}` 은 같은 빈칸이다. 그런데 화면이 템플릿부터 물으니
///    사용자는 템플릿마다 빈칸을 새로 만드는 줄 알고 이름을 조금씩 다르게 적었다.
///    이름이 갈라지면 값도 갈라진다. 그래서 화면을 뒤집었다.
///
/// ⚠️ 쓰는 곳이 없어진 빈칸도 값이 남아 있으면 보여 준다. 안 보이면 지울 수도 없다.
struct PlaceholderManagementView: View {
    let allMemos: [Memo]
    @Environment(\.appTheme) private var theme

    @State private var summaries: [PlaceholderSummary] = []
    /// 지울지 물어보는 중인 빈칸. 값이 있으면 곧 확인 창이 떠 있다는 뜻이다.
    @State private var pendingDelete: PlaceholderSummary?
    /// 이름을 바꾸는 중인 빈칸.
    @State private var renaming: PlaceholderSummary?
    /// 새 빈칸을 만드는 중.
    @State private var creating = false
    /// 방금 만든 빈칸. 목록에서 잠깐 짚어 준다 - 만들었는데 어디 갔는지 모르면 또 만든다.
    @State private var justCreated: String?
    /// 쓰지 않는 빈칸을 한 번에 지울지 물어보는 중.
    @State private var confirmingSweep = false

    /// 지금 어느 단축어도 쓰지 않는 빈칸들. 지워도 되는 것은 이것뿐이다
    /// (쓰는 곳이 있는 빈칸은 본문에서 다시 읽어 들이므로 지워도 되살아난다).
    private var orphans: [PlaceholderSummary] { summaries.filter(\.isOrphan) }

    var body: some View {
        Group {
            if summaries.isEmpty {
                emptyState
            } else {
                list
            }
        }
        .navigationTitle(NSLocalizedString("빈칸 관리", comment: "Placeholder management title (by name)"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .solidNavBar(theme.bg)
        .toolbar {
            // 왼쪽은 돌아가는 자리다. 만들기는 오른쪽 끝에 둔다.
            ToolbarItem(placement: .primaryAction) {
                Button {
                    creating = true
                } label: {
                    Label(NSLocalizedString("빈칸 추가", comment: "Add placeholder"),
                          systemImage: AppSymbol.plus)
                }
                .accessibilityLabel(NSLocalizedString("빈칸 추가", comment: "Add placeholder"))
            }
        }
        .onAppear(perform: reload)
        .sheet(item: $renaming) { summary in
            PlaceholderRenameSheet(summary: summary, onDone: reload)
        }
        .sheet(isPresented: $creating) {
            PlaceholderCreateSheet { token in
                justCreated = token
                reload()
            }
        }
        .alert(item: $pendingDelete) { summary in
            Alert(
                title: Text(String(format: NSLocalizedString("'%@' 빈칸을 지울까요?",
                                                             comment: "Delete placeholder confirmation title"),
                                   summary.displayName)),
                message: Text(String(format: NSLocalizedString("저장해 둔 값 %d개가 함께 사라져요. 이 빈칸을 쓰는 단축어는 없습니다.",
                                                               comment: "Delete placeholder confirmation message"),
                                     summary.valueCount)),
                primaryButton: .destructive(Text(NSLocalizedString("삭제", comment: "Delete"))) {
                    delete(summary)
                },
                secondaryButton: .cancel(Text(NSLocalizedString("취소", comment: "Cancel")))
            )
        }
        .alert(NSLocalizedString("쓰지 않는 빈칸을 모두 지울까요?", comment: "Sweep orphan placeholders title"),
               isPresented: $confirmingSweep) {
            Button(NSLocalizedString("모두 지우기", comment: "Delete all unused placeholders"), role: .destructive) {
                orphans.forEach(delete)
            }
            Button(NSLocalizedString("취소", comment: "Cancel"), role: .cancel) {}
        } message: {
            Text(String(format: NSLocalizedString("빈칸 %1$d개와 거기 저장해 둔 값 %2$d개가 사라져요. 쓰는 단축어는 하나도 없습니다.",
                                                  comment: "Sweep orphan placeholders message"),
                        orphans.count, orphans.reduce(0) { $0 + $1.valueCount }))
        }
    }

    /// 쓰지 않는 빈칸이 여러 개일 때만 나오는 줄. 하나씩 미는 것보다 이쪽이 빠르다.
    private var sweepSection: some View {
        Section {
            Button(role: .destructive) {
                confirmingSweep = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: AppSymbol.trash)
                    Text(String(format: NSLocalizedString("쓰지 않는 빈칸 %d개 지우기",
                                                          comment: "Sweep orphan placeholders button"),
                                orphans.count))
                }
            }
        }
    }

    private func delete(_ summary: PlaceholderSummary) {
        MemoStore.shared.deletePlaceholder(summary.token)
        reload()
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: AppSymbol.curlybraces)
                .font(.system(size: 50))
                .foregroundColor(theme.textFaint)
            Text(NSLocalizedString("아직 빈칸이 없어요", comment: "No placeholders yet"))
                .font(.headline)
                .foregroundColor(theme.textMuted)
            Text(NSLocalizedString("내용에 { }로 감싼 자리를 넣으면 여기 모여요. 이름이 같으면 여러 단축어가 값을 함께 씁니다.",
                                   comment: "No placeholders description"))
                .font(.body)
                .foregroundColor(theme.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            // 빈 화면은 **막다른 길이 아니어야 한다.** 여기서 바로 하나 만들 수 있다.
            Button {
                creating = true
            } label: {
                Label(NSLocalizedString("빈칸 추가", comment: "Add placeholder"),
                      systemImage: AppSymbol.plus)
                    .font(.body.weight(.semibold))
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(theme.accent)
                    .foregroundColor(Color.accentForeground)
                    .cornerRadius(theme.radiusMd)
            }
            .buttonStyle(.squish)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var list: some View {
        List {
            if orphans.count >= 2 { sweepSection }
            Section {
                ForEach(summaries) { summary in
                    FoldLink {
                        PlaceholderDetailView(summary: summary, allMemos: allMemos, onChange: reload)
                    } label: {
                        row(summary)
                    }
                    // 방금 만든 줄을 잠깐 짚어 준다. 목록이 길면 새로 생긴 것이 어디 있는지 안 보인다.
                    .listRowBackground(summary.token == justCreated
                                       ? theme.accent.opacity(0.12)
                                       : Color.clear)
                    // ⚠️ **쓰는 단축어가 없는 것만** 지울 수 있다. 쓰는 곳이 있는 빈칸을 지우면
                    //    다음에 본문을 읽을 때 그 자리에서 다시 살아난다. 지워지지 않는 삭제
                    //    버튼을 보여 주느니 아예 내놓지 않는다.
                    .swipeActions(edge: .trailing) {
                        if summary.isOrphan {
                            Button(role: .destructive) {
                                pendingDelete = summary
                            } label: {
                                Label(NSLocalizedString("삭제", comment: "Delete"), systemImage: AppSymbol.trash)
                            }
                        }
                        // 이름 바꾸기는 쓰는 곳이 있어도 된다. 본문의 이름까지 함께 바꾸기 때문이다.
                        Button {
                            renaming = summary
                        } label: {
                            Label(NSLocalizedString("이름 바꾸기", comment: "Rename placeholder"),
                                  systemImage: AppSymbol.pencil)
                        }
                        .tint(.indigo)
                    }
                }
            } footer: {
                Text(NSLocalizedString("빈칸은 이름으로 묶여요. 여러 단축어에서 같은 이름을 쓰면 값도 함께 씁니다.",
                                       comment: "Placeholder management footer"))
            }
        }
    }

    private func row(_ summary: PlaceholderSummary) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(summary.displayName)
                    .font(.headline)
                    .foregroundColor(theme.text)

                // ⚠️ 두 갈래를 **색으로** 가른다. 숫자 칸은 값을 저장하지 않아서
                //    아래에 보이는 것이 아예 다르다.
                Text(summary.isNumeric
                     ? NSLocalizedString("숫자 입력", comment: "Numeric placeholder badge")
                     : NSLocalizedString("선택지", comment: "Selection placeholder badge"))
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(summary.isNumeric ? .accentColor : .indigo)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background((summary.isNumeric ? Color.accentColor : Color.indigo).opacity(0.12))
                    .cornerRadius(theme.radiusXs)
            }

            Text(subtitle(summary))
                .font(.caption)
                .foregroundColor(summary.isOrphan ? .orange : theme.textMuted)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func subtitle(_ summary: PlaceholderSummary) -> String {
        // 방금 만든 빈칸은 "쓰는 곳 없음" 이 아니라 **다음에 할 일**을 말해 준다.
        if summary.memos.isEmpty, summary.valueCount == 0 {
            return NSLocalizedString("값을 넣고 단축어에서 { }로 불러 쓰세요",
                                     comment: "Freshly created placeholder subtitle")
        }
        if summary.isOrphan {
            return String(format: NSLocalizedString("쓰는 단축어 없음, 값 %d개",
                                                    comment: "Orphan placeholder subtitle"),
                          summary.valueCount)
        }
        if summary.isNumeric {
            return String(format: NSLocalizedString("단축어 %d곳에서 씀",
                                                    comment: "Placeholder usage subtitle (numeric)"),
                          summary.memos.count)
        }
        return String(format: NSLocalizedString("단축어 %1$d곳에서 씀, 값 %2$d개",
                                                comment: "Placeholder usage subtitle"),
                      summary.memos.count, summary.valueCount)
    }

    private func reload() {
        summaries = PlaceholderCatalog.summaries(from: allMemos)
    }
}

// MARK: - 이름 바꾸기

/// 빈칸 이름을 바꾸는 작은 시트.
///
/// ⚠️ 이름 바꾸기는 **남의 본문을 고치는 일**이다(`{옛이름}` → `{새이름}`).
///    그래서 몇 개가 바뀌는지 먼저 보여 주고, 누르기 전에 알 수 있게 한다.
struct PlaceholderRenameSheet: View {
    let summary: PlaceholderSummary
    var onDone: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @State private var name: String = ""
    @State private var failure: String?
    @FocusState private var focused: Bool

    var body: some View {
        sheetBody
            .foldSheetCompanion(title: NSLocalizedString("미리보기", comment: "Preview"),
                                value: FoldPlaceholderRenameCompanion.Draft(token: summary.token, newName: name,
                                                                            memoIDs: summary.memos.map(\.id))) {
                FoldPlaceholderRenameCompanion(draft: $0)
            }
    }

    @ViewBuilder
    private var sheetBody: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(NSLocalizedString("빈칸 이름", comment: "Placeholder name field"), text: $name)
                        .focused($focused)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        #endif
                        .onSubmit(rename)
                        .leeoShake(trigger: failure, when: failure != nil)
                } footer: {
                    if let failure {
                        Text(failure).foregroundColor(theme.danger)
                    } else if summary.memos.isEmpty {
                        Text(NSLocalizedString("이 빈칸을 쓰는 단축어는 없어요. 저장해 둔 값만 새 이름으로 따라갑니다.",
                                               comment: "Rename footer for orphan placeholder"))
                    } else {
                        Text(String(format: NSLocalizedString("단축어 %d개의 내용에서 이 이름이 함께 바뀝니다.",
                                                              comment: "Rename footer with affected snippet count"),
                                    summary.memos.count))
                    }
                }
            }
            .navigationTitle(NSLocalizedString("이름 바꾸기", comment: "Rename placeholder title"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .solidNavBar(theme.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("취소", comment: "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(NSLocalizedString("저장", comment: "Save"), action: rename)
                        .fontWeight(.semibold)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                name = summary.displayName
                focused = true
            }
        }
    }

    private func rename() {
        switch MemoStore.shared.renamePlaceholder(summary.token, to: name) {
        case .renamed, .unchanged:
            onDone()
            dismiss()
        case .invalidName:
            failure = NSLocalizedString("쓸 수 있는 이름이 아니에요. 중괄호 없이 적어 주세요.",
                                        comment: "Rename error: invalid name")
        case .reservedName:
            failure = NSLocalizedString("앱이 알아서 채우는 이름이라 쓸 수 없어요. 다른 이름으로 적어 주세요.",
                                        comment: "Rename error: reserved auto variable name")
        case .nameTaken:
            failure = NSLocalizedString("이미 있는 빈칸 이름이에요. 둘을 합치지는 않아요.",
                                        comment: "Rename error: name already exists")
        }
    }
}

// MARK: - 빈칸 만들기

/// 새 빈칸을 손으로 만드는 작은 시트.
///
/// ⚠️ 이름 규칙은 이름 바꾸기와 **같은 곳**을 본다(`MemoStore.createPlaceholder`).
///    한쪽만 느슨하면 만들 수는 있는데 못 바꾸는 이름이 생긴다.
struct PlaceholderCreateSheet: View {
    /// 만든 빈칸의 토큰(`{이름}`)을 돌려준다.
    var onCreated: (String) -> Void = { _ in }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @State private var name: String = ""
    @State private var failure: String?
    @FocusState private var focused: Bool

    var body: some View {
        sheetBody
            .foldSheetCompanion(title: NSLocalizedString("미리보기", comment: "Preview"), value: name) { name in
                FoldFilledTextCompanion(text: name.isEmpty ? "" : "{\(name)}")
            }
    }

    @ViewBuilder
    private var sheetBody: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(NSLocalizedString("빈칸 이름", comment: "Placeholder name field"), text: $name)
                        .focused($focused)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        #endif
                        .onSubmit(create)
                        .leeoShake(trigger: failure, when: failure != nil)
                } footer: {
                    if let failure {
                        Text(failure).foregroundColor(theme.danger)
                    } else {
                        Text(NSLocalizedString("중괄호 없이 이름만 적어 주세요. 단축어 내용에 {이름}처럼 적으면 이 빈칸을 불러 씁니다.",
                                               comment: "Create placeholder footer"))
                    }
                }
            }
            .navigationTitle(NSLocalizedString("빈칸 추가", comment: "Add placeholder"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .solidNavBar(theme.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("취소", comment: "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(NSLocalizedString("만들기", comment: "Create"), action: create)
                        .fontWeight(.semibold)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear { focused = true }
        }
    }

    private func create() {
        switch MemoStore.shared.createPlaceholder(name) {
        case .created(let token):
            HapticManager.shared.success()
            onCreated(token)
            dismiss()
        case .invalidName:
            failure = NSLocalizedString("쓸 수 있는 이름이 아니에요. 중괄호 없이 적어 주세요.",
                                        comment: "Rename error: invalid name")
        case .reservedName:
            failure = NSLocalizedString("앱이 알아서 채우는 이름이라 쓸 수 없어요. 다른 이름으로 적어 주세요.",
                                        comment: "Rename error: reserved auto variable name")
        case .nameTaken:
            failure = NSLocalizedString("이미 있는 빈칸 이름이에요. 둘을 합치지는 않아요.",
                                        comment: "Rename error: name already exists")
        }
    }
}

// MARK: - 빈칸 하나

/// 빈칸 하나에 딸린 것 전부 - 저장해 둔 값과, 이 빈칸을 쓰는 단축어들.
struct PlaceholderDetailView: View {
    let summary: PlaceholderSummary
    let allMemos: [Memo]
    /// 값을 고치면 앞 화면의 개수도 다시 세게 한다.
    var onChange: () -> Void = {}
    /// 열자마자 값 추가 칸에 커서를 둔다. 키보드의 + 로 왔을 때(`PlaceholderValueAddSheet`).
    var focusesNewValue: Bool = false

    @Environment(\.appTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var values: [PlaceholderValue] = []
    @State private var newValue: String = ""
    @FocusState private var newValueFocused: Bool
    @State private var pendingDelete: PlaceholderValue?
    @State private var showDeleteAlert = false
    /// 이 빈칸의 이름을 바꾸는 중.
    @State private var renaming = false

    var body: some View {
        List {
            if summary.isNumeric {
                Section {
                    Text(NSLocalizedString("금액이나 수량처럼 매번 달라지는 값은 저장하지 않아요. 쓸 때 숫자판이 열립니다.",
                                           comment: "Numeric placeholder explanation"))
                        .font(.body)
                        .foregroundColor(theme.textMuted)
                }
            } else {
                valuesSection
            }

            usageSection
        }
        .navigationTitle(summary.displayName)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task {
            guard focusesNewValue, !summary.isNumeric else { return }
            // 시트가 다 올라온 뒤에 잡아야 키보드가 뜬다. 바로 잡으면 무시된다.
            try? await Task.sleep(for: .milliseconds(450))
            newValueFocused = true
        }
        .solidNavBar(theme.bg)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    renaming = true
                } label: {
                    Label(NSLocalizedString("이름 바꾸기", comment: "Rename placeholder"),
                          systemImage: AppSymbol.pencil)
                }
            }
        }
        .sheet(isPresented: $renaming) {
            PlaceholderRenameSheet(summary: summary) {
                // ⚠️ 이름이 바뀌면 이 화면이 들고 있는 summary 는 **옛 이름**이다.
                //    그대로 두면 값이 안 보이고, 여기서 더 고치면 옛 이름 아래에 쓰인다.
                //    목록으로 돌아가 새 이름으로 다시 들어가게 한다.
                onChange()
                dismiss()
            }
        }
        .onAppear { values = MemoStore.shared.loadPlaceholderValues(for: summary.token) }
        .alert(NSLocalizedString("삭제 확인", comment: "Delete confirmation"), isPresented: $showDeleteAlert) {
            Button(NSLocalizedString("취소", comment: "Cancel"), role: .cancel) { pendingDelete = nil }
            Button(NSLocalizedString("삭제", comment: "Delete"), role: .destructive) {
                if let v = pendingDelete {
                    MemoStore.shared.deletePlaceholderValue(valueId: v.id, for: summary.token)
                    values = MemoStore.shared.loadPlaceholderValues(for: summary.token)
                    onChange()
                }
                pendingDelete = nil
            }
        } message: {
            if let v = pendingDelete {
                Text(String(format: NSLocalizedString("'%@'을(를) 삭제하시겠습니까?", comment: "Delete value confirmation"), v.value))
            }
        }
    }

    private var valuesSection: some View {
        Section {
            ForEach(values) { value in
                VStack(alignment: .leading, spacing: 2) {
                    Text(value.value)
                        .font(.body)
                        .foregroundColor(theme.text)
                    if !value.sourceMemoTitle.isEmpty {
                        Text(String(format: NSLocalizedString("%@에서 넣음", comment: "Value source memo"),
                                    value.sourceMemoTitle))
                            .font(.caption)
                            .foregroundColor(theme.textFaint)
                    }
                }
                .swipeActions {
                    Button(role: .destructive) {
                        pendingDelete = value
                        showDeleteAlert = true
                    } label: {
                        Label(NSLocalizedString("삭제", comment: "Delete"), systemImage: AppSymbol.trash)
                    }
                }
            }
            .onMove(perform: moveValues)

            HStack {
                TextField(NSLocalizedString("값 추가", comment: "Add placeholder value"), text: $newValue)
                    .focused($newValueFocused)
                    .onSubmit(addValue)
                    // 빈칸 이름이 카드번호·여권번호 같은 타입 이름이면 적는 대로 그 모양으로 다듬는다.
                    .keyboardType(valueFormat?.keyboardType ?? .default)
                    .textInputAutocapitalization(valueFormat?.autocapitalization ?? .sentences)
                    .onChange(of: newValue) { _, typed in
                        guard let format = valueFormat else { return }
                        let formatted = format.format(typed)
                        if formatted != typed { newValue = formatted }
                    }
                Button(action: addValue) {
                    Image(systemName: AppSymbol.plusCircleFill)
                        .foregroundColor(newValue.trimmingCharacters(in: .whitespaces).isEmpty
                                         ? theme.textFaint : .accentColor)
                }
                .buttonStyle(.squish)
                .disabled(newValue.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel(NSLocalizedString("값 추가", comment: "Add placeholder value"))
            }
            if let status = valueFormat?.check(newValue) {
                ValueFormatStatusLine(status: status)
            }
        } header: {
            HStack {
                Text(NSLocalizedString("저장해 둔 값", comment: "Saved values section"))
                Spacer()
                // 값이 둘 이상일 때만 - 하나뿐인 목록에 순서 바꾸기가 서 있으면 누를 것이 없다.
                if values.count > 1 { EditButton().font(.footnote) }
            }
        } footer: {
            Text(NSLocalizedString("이 값들은 이 빈칸을 쓰는 모든 단축어에서 함께 보여요. 끌어서 순서를 바꾸면 채울 때도 그 순서로 보여요.",
                                   comment: "Saved values footer"))
        }
    }

    private var usageSection: some View {
        Section {
            if summary.memos.isEmpty {
                Text(NSLocalizedString("이 빈칸을 쓰는 단축어가 없어요. 값만 남아 있습니다.",
                                       comment: "Orphan placeholder detail"))
                    .font(.body)
                    .foregroundColor(Color("OrangeText"))
            } else {
                ForEach(summary.memos) { reference in
                    if let memo = allMemos.first(where: { $0.id == reference.id }) {
                        FoldLink {
                            TemplateDetailPlaceholderView(template: memo)
                        } label: {
                            Text(memo.title.templateAwareAttributed(theme: theme, font: .body))
                        }
                    } else {
                        Text(reference.title)
                    }
                }
            }
        } header: {
            Text(NSLocalizedString("이 빈칸을 쓰는 단축어", comment: "Placeholder usage section"))
        }
    }

    /// 값 순서를 손으로 바꾼다.
    ///
    /// ⚠️ 예전에는 **쓸 때마다 맨 앞으로 끌어올려** 순서가 저절로 바뀌었다(`addPlaceholderValue`).
    ///    자리를 외워 두고 고르던 사람은 누를 때마다 다시 찾아야 했다. 이제 여기서 정한 순서가
    ///    그대로 남고, 채우는 창의 칩도 같은 순서로 선다.
    private func moveValues(from source: IndexSet, to destination: Int) {
        values.move(fromOffsets: source, toOffset: destination)
        MemoStore.shared.savePlaceholderValues(values, for: summary.token)
        HapticManager.shared.selection()
        onChange()
    }

    /// 빈칸 이름이 타입 이름과 같으면 그 입력 틀(`ValueFormat`). 아니면 nil.
    private var valueFormat: ValueFormat? { ValueFormat(placeholder: summary.token) }

    private func addValue() {
        let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        // 관리 화면에서 직접 넣은 값이라 출처가 될 단축어가 없다. 쓰는 곳이 있으면 그중 첫째를
        // 출처로 적고, 없으면 이 화면에서 넣었다고 남긴다.
        let source = summary.memos.first
        MemoStore.shared.addPlaceholderValue(
            trimmed,
            for: summary.token,
            sourceMemoId: source?.id ?? UUID(),
            sourceMemoTitle: source?.title ?? NSLocalizedString("빈칸 관리", comment: "Placeholder management title (by name)")
        )
        values = MemoStore.shared.loadPlaceholderValues(for: summary.token)
        newValue = ""
        onChange()
    }
}

// MARK: - 키보드의 + 로 온 값 추가

/// 키보드 빈칸 채우기의 + 가 연다(`clipkeyboard://placeholder?token=`).
///
/// 빈칸 값은 템플릿마다가 아니라 **빈칸 이름마다** 저장된다. 그래서 그 빈칸의 상세 화면을
/// 열고 값 추가 칸에 커서를 둔다. 다 적고 키보드로 돌아가면 새 값이 칩으로 서 있다.
struct PlaceholderValueAddSheet: View {
    let token: String

    @Environment(\.dismiss) private var dismiss
    @State private var allMemos: [Memo] = []

    /// 지금 이 빈칸을 쓰는 단축어로 요약을 만든다. 못 찾으면(방금 지운 템플릿 등) 빈 요약.
    private var summary: PlaceholderSummary {
        PlaceholderCatalog.summaries(from: allMemos).first { $0.token == token }
            ?? PlaceholderSummary(token: token, valueCount: 0, memos: [])
    }

    var body: some View {
        NavigationStack {
            PlaceholderDetailView(summary: summary, allMemos: allMemos, focusesNewValue: true)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(NSLocalizedString("완료", comment: "Done")) { dismiss() }
                    }
                }
        }
        .onAppear {
            allMemos = (try? MemoStore.shared.load(type: .memo)) ?? MemoStore.shared.memos
        }
    }
}
