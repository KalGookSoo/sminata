//

import SwiftUI

/// 운동계획 파일에 들어갈 내용을 보내기 전에 확인하는 화면.
struct PlanShareView: View {
    @Environment(\.dismiss) private var dismiss

    @State var file: PlanFile
    @State private var name = ""
    @State private var description = ""
    @State private var difficulty = ""
    @State private var author = ""
#if os(macOS)
    @State private var sharingItems: [Any]?
#endif

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("아래 내용이 그대로 전달됩니다. 결과와 상태는 넣지 않습니다. 보낸 뒤에는 되돌릴 수 없고, 링크를 가진 사람은 누구나 내용을 볼 수 있습니다.")
                        .foregroundStyle(.secondary)
                    if link == nil {
                        Text("내용이 길어 링크에 담을 수 없습니다. 파일로 보내세요.")
                    }
                }
                Section {
                    TextField("이름", text: $name)
                    TextField("설명", text: $description, axis: .vertical)
                    TextField("난이도", text: $difficulty)
                    TextField("만든 사람", text: $author)
                } header: {
                    Text("프로그램 정보")
                } footer: {
                    Text("적은 항목만 넣습니다. 비워 두어도 보낼 수 있습니다.")
                }
                ForEach(days, id: \.date) { day in
                    Section {
                        ForEach(day.plans) { plan in
                            PlanRow(plan: plan)
                        }
                    } header: {
                        Text(day.date, format: .dateTime.year().month().day().weekday())
                            .monospacedDigit()
                    }
                }
            }
            .formStyle(.grouped)
            .onChange(of: program) { file.program = program }
            .navigationTitle("운동계획 보내기")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Menu("보내기", systemImage: "square.and.arrow.up") {
#if os(macOS)
                        Button("파일로 보내기", systemImage: "doc") {
                            let url = FileManager.default.temporaryDirectory.appending(path: "운동계획.sminata")
                            if (try? file.encoded().write(to: url)) != nil {
                                sharingItems = [url]
                            }
                        }
                        if let link {
                            Button("링크로 보내기", systemImage: "link") {
                                sharingItems = [link]
                            }
                        }
#else
                        ShareLink(item: file, preview: SharePreview("운동계획 \(file.plans.count)개")) {
                            Label("파일로 보내기", systemImage: "doc")
                        }
                        if let link {
                            ShareLink(item: link) {
                                Label("링크로 보내기", systemImage: "link")
                            }
                        }
#endif
                    }
                    .help("보내기")
#if os(macOS)
                    .background(SharingPicker(items: $sharingItems))
#endif
                }
            }
        }
#if os(macOS)
        .frame(minWidth: SheetSize.width, minHeight: SheetSize.height)
#endif
    }

    /// 링크에 담기에 너무 길면 `nil`이다.
    private var link: URL? {
        try? PlanLink.url(for: file)
    }

    private var program: PlanFile.Program? {
        PlanFile.Program(name: name, description: description, difficulty: difficulty, author: author)
    }

    private var days: [(date: Date, plans: [PlanFile.Plan])] {
        Dictionary(grouping: file.plans) { $0.storedDay!.localDay() }
            .sorted { $0.key < $1.key }
            .map { (date: $0.key, plans: $0.value) }
    }
}
