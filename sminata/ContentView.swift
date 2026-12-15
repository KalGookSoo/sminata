//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkoutLog.storedDay, order: .reverse) private var logs: [WorkoutLog]

    var body: some View {
        NavigationViewWrapper {
            List {
                ForEach(logs) { log in
                    NavigationLink {
                        Text(log.exercise)
                    } label: {
                        LabeledContent(log.exercise) {
                            Text(log.date, format: .dateTime.year().month().day())
                                .monospacedDigit()
                        }
                    }
                }
                .onDelete(perform: deleteLogs)
            }
#if os(macOS)
            .navigationSplitViewColumnWidth(min: 180, ideal: 200)
#endif
            .toolbar {
#if os(iOS)
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                }
#endif
                ToolbarItem {
                    Button(action: addLog) {
                        Label("기록 추가", systemImage: "plus")
                    }
                }
            }
        }
    }

    private func addLog() {
        withAnimation {
            modelContext.insert(WorkoutLog(date: .now, exercise: "새 운동"))
        }
    }

    private func deleteLogs(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(logs[index])
            }
        }
    }
}

fileprivate struct NavigationViewWrapper<Content: View>: View {
    let content: () -> Content

    var body: some View {
#if os(macOS)
        NavigationSplitView {
            content()
        } detail: {
            Text("기록을 선택하세요")
        }
#else
        NavigationStack {
            content()
        }
#endif
    }
}

#Preview {
    ContentView()
        .modelContainer(for: WorkoutLog.self, inMemory: true)
}
