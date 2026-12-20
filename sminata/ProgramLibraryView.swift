//

import SwiftData
import SwiftUI

/// 개발자가 올린 운동 프로그램을 고르는 화면. 고른 프로그램은 미리보기에서 확인한 뒤에 추가한다.
struct ProgramLibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.today) private var today

    @State private var programs: [ProgramLibrary.Entry]?
    @State private var searchText = ""
#if os(macOS)
    @FocusState private var isSearchFocused: Bool
#endif
    @State private var loadError: String?
    /// 미리보기를 열려고 파일을 받고 있는 프로그램.
    @State private var opening: ProgramLibrary.Entry?
    @State private var planImport: PlanImport?
    @State private var openError: String?

    var body: some View {
        let matches = programs?.filter { $0.matches(searchText) }
        NavigationStack {
            List {
                if let matches {
                    ForEach(matches) { program in
                        // 프로그램마다 묶음을 나눠 카드처럼 보이게 한다.
                        Section {
                            Button {
                                opening = program
                            } label: {
                                row(program)
                            }
                            .buttonStyle(.plain)
                            .disabled(opening != nil)
                        }
                    }
                    if searchText.isEmpty {
                        Section {
                            Link("프로그램 제안하기", destination: .website.appending(path: "support"))
                        } footer: {
                            Text("직접 만든 프로그램을 보내는 방법을 웹 페이지에서 안내합니다.")
                        }
                    }
                }
            }
#if os(iOS)
            .listSectionSpacing(Spacing.large)
#endif
            .overlay {
                if let loadError {
                    ContentUnavailableView {
                        Label("프로그램을 불러오지 못했습니다", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(loadError)
                    } actions: {
                        Button("다시 시도") { self.loadError = nil }
                    }
                } else if programs == nil {
                    ProgressView()
                } else if programs?.isEmpty == true {
                    ContentUnavailableView("프로그램이 없습니다", systemImage: "books.vertical")
                } else if matches?.isEmpty == true {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .searchable(text: $searchText, prompt: "이름이나 종목 검색")
#if os(macOS)
            .searchFocused($isSearchFocused)
            .focusedSceneValue(\.isSearchFocused, $isSearchFocused)
#endif
            .navigationTitle("프로그램")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
            }
            // 다시 시도하면 오류를 지우므로 목록을 다시 읽는다.
            .task(id: loadError == nil) {
                if loadError == nil, programs == nil { await load() }
            }
            .task(id: opening?.id) {
                if let opening { await open(opening) }
            }
            .sheet(item: $planImport) { planImport in
                PlanImportView(planImport: planImport, link: try? PlanLink.url(for: planImport.file))
            }
            .alert(
                "프로그램을 열지 못했습니다",
                isPresented: Binding { openError != nil } set: { if !$0 { openError = nil } },
                presenting: openError
            ) { _ in
            } message: { message in
                Text(message)
            }
        }
#if os(macOS)
        .frame(minWidth: 420, minHeight: 520)
#endif
    }

    private func row(_ program: ProgramLibrary.Entry) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        Text(program.name).font(.headline)
                        Spacer()
                        chip(program.difficulty)
                    }
                    VStack(alignment: .leading, spacing: Spacing.small) {
                        Text(program.name).font(.headline)
                        chip(program.difficulty)
                    }
                    // 긴 이름을 잘라내지 않고 줄을 바꾼다.
                    .fixedSize(horizontal: false, vertical: true)
                }
                // 전체 설명은 프로그램을 고르면 미리보기에서 보여 준다.
                Text(program.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                if !program.summary.isEmpty {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: Spacing.small) {
                            ForEach(program.summary, id: \.self, content: chip)
                        }
                        VStack(alignment: .leading, spacing: Spacing.small) {
                            ForEach(program.summary, id: \.self, content: chip)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if opening?.id == program.id {
                ProgressView()
            }
        }
        .padding(.vertical, Spacing.small)
        .contentShape(.rect)
    }

    private func chip(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.medium))
            .monospacedDigit()
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small)
            .background(.fill.tertiary, in: Capsule())
    }

    private func load() async {
        do {
            programs = try await ProgramLibrary.load().programs
        } catch is CancellationError {
        } catch {
            loadError = error.localizedDescription
        }
    }

    private func open(_ program: ProgramLibrary.Entry) async {
        defer { opening = nil }
        do {
            let file = try await ProgramLibrary.plan(of: program)
            var planImport = try PlanImport(file: file, context: modelContext)
            // 올린 파일의 날짜는 예시이므로 오늘부터 시작하는 일정으로 보여 준다.
            planImport.startDate = today
            self.planImport = planImport
        } catch is CancellationError {
        } catch {
            openError = error.localizedDescription
        }
    }
}
