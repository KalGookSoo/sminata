//

import SwiftData
import SwiftUI

/// 1RM을 기준으로 특정 퍼센트의 무게를 구하는 화면. 결과를 저장하지 않는다.
struct PercentageCalculatorView: View {
    @Query(sort: OneRepMax.listOrder) private var records: [OneRepMax]

    @AppStorage("toolUnit") private var unit = Weight.Unit.kg
    @AppStorage(WeightRoundingPicker.key) private var rounding = Weight.Rounding.nearest
    @State private var input = ""
    @State private var percentage = 75.0

    var body: some View {
        Form {
            Section {
                Picker("단위", selection: $unit) {
                    ForEach(Weight.Unit.allCases, id: \.self) { unit in
                        Text(unit.rawValue).tag(unit)
                    }
                }
                .pickerStyle(.segmented)
                LabeledContent("1RM") {
                    HStack(spacing: Spacing.small) {
                        TextField("1RM", text: $input, prompt: Text("0"))
                            .labelsHidden()
                            .multilineTextAlignment(.trailing)
#if os(iOS)
                            .keyboardType(.decimalPad)
#endif
                        Text(unit.rawValue).foregroundStyle(.secondary)
                    }
                    .monospacedDigit()
                }
                if !latest.isEmpty {
                    Menu {
                        ForEach(latest, id: \.exercise) { record in
                            Button("\(record.exercise) \(record.weight.text)") {
                                unit = record.weight.unit
                                input = Weight.number(record.weight.value)
                            }
                        }
                    } label: {
                        // 글자 옆의 빈 곳을 눌러도 열리게 한다.
                        Text("내 1RM에서 고르기")
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                    }
                }
            }
            Section {
                VStack(spacing: Spacing.small) {
                    Text("1RM의 \(Int(percentage))%")
                        .foregroundStyle(.secondary)
                    Text(oneRepMax?.percentage(Int(percentage)).rounded(rounding).text ?? "–")
                        .font(.largeTitle.bold())
                }
                .monospacedDigit()
                .frame(maxWidth: .infinity)
                .listRowSeparator(.hidden)
                .accessibilityElement(children: .combine)
                Slider(value: $percentage, in: 1...100) { Text("퍼센트") }
                    .labelsHidden()
                    .accessibilityValue("\(Int(percentage))%")
            }
            Section {
                WeightRoundingPicker(rounding: $rounding)
                if let oneRepMax {
                    PercentageRows(weight: oneRepMax, rounding: rounding)
                }
            }
        }
        .readableWidth()
    }

    private var oneRepMax: Weight? {
        Weight.value(from: input).map { Weight(value: $0, unit: unit) }
    }

    /// 종목별 최신 1RM 중 무게로 읽을 수 있는 것.
    private var latest: [(exercise: String, weight: Weight)] {
        OneRepMax.groupedByExercise(records).compactMap { group in
            Weight(load: group.records[0].load).map { (exercise: group.exercise, weight: $0) }
        }
    }
}

#Preview {
    PercentageCalculatorView()
        .modelContainer(for: OneRepMax.self, inMemory: true)
}
