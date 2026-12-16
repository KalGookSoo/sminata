//

import Foundation

/// 부하 텍스트에서 읽은 무게. 저장하지 않고 계산할 때만 쓴다.
struct Weight: Equatable {
    enum Unit: String, CaseIterable {
        case kg
        case lb
    }

    static let kilogramsPerPound = 0.45359237

    var value: Double
    var unit: Unit

    init(value: Double, unit: Unit) {
        self.value = value
        self.unit = unit
    }

    /// 숫자 하나와 단위로 된 텍스트만 읽는다. `맨몸`, `60~70kg`, `20kg x 2`처럼 하나로 정할 수 없으면 `nil`이다.
    init?(load: String) {
        guard let match = load.lowercased().wholeMatch(of: /\s*(\d+(?:\.\d+)?)\s*(kg|킬로그램|킬로|lbs?|파운드)\s*/),
              let value = Double(match.1)
        else { return nil }
        self.init(value: value, unit: match.2.hasPrefix("k") || match.2.hasPrefix("킬") ? .kg : .lb)
    }

    /// 단위 없이 숫자만 적은 부하인지. 잘못 입력한 값으로 보고 계산에서 뺀다.
    static func isMissingUnit(_ load: String) -> Bool {
        load.wholeMatch(of: /\s*\d+(?:\.\d+)?\s*/) != nil
    }

    /// 단위 없이 숫자만 적은 부하에 단위를 붙인 값. 그 밖의 부하에는 제안하지 않는다.
    static func suggestions(for load: String) -> [String] {
        guard isMissingUnit(load) else { return [] }
        return Unit.allCases.map { load.trimmingCharacters(in: .whitespacesAndNewlines) + $0.rawValue }
    }

    func converted(to unit: Unit) -> Weight {
        switch (self.unit, unit) {
        case (.kg, .lb): Weight(value: value / Self.kilogramsPerPound, unit: .lb)
        case (.lb, .kg): Weight(value: value * Self.kilogramsPerPound, unit: .kg)
        case (.kg, .kg), (.lb, .lb): self
        }
    }

    /// Epley 공식으로 추정한 1RM. 1회이면 무게 그대로다.
    func estimatedOneRepMax(reps: Int) -> Weight {
        reps == 1 ? self : Weight(value: value * (1 + Double(reps) / 30), unit: unit)
    }

    func percentage(_ percentage: Int) -> Weight {
        Weight(value: value * Double(percentage) / 100, unit: unit)
    }

    /// 도구의 숫자 칸에 입력한 값. 소수점 자리에 쉼표를 쓰는 키보드도 받고, 백만 이상은 받지 않는다.
    static func value(from input: String) -> Double? {
        let input = input.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard input.wholeMatch(of: /\d+(?:\.\d*)?|\.\d+/) != nil else { return nil }
        return Double(input).flatMap { $0 < 1_000_000 ? $0 : nil }
    }

    /// 소수 첫째 자리까지 나타낸 텍스트.
    var text: String { Self.number(value) + unit.rawValue }

    static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)).grouping(.never))
    }
}
