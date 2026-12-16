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
                        Button {
                            opening = program
                        } label: {
                            row(program)
                        }
                        .buttonStyle(.plain)
                        .disabled(opening != nil)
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
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text(program.name).font(.headline)
                Text(program.description)
                Text(program.difficulty).foregroundStyle(.secondary)
            }
            Spacer()
            if opening?.id == program.id {
                ProgressView()
            }
        }
        .contentShape(.rect)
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
